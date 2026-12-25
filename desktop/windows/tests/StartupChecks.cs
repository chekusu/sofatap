using SofaTap.Desktop;

internal static class StartupChecks
{
    internal static int Run()
    {
        var count = 0;
        void Check(bool condition, string name) { if (!condition) throw new Exception(name); count++; }
        var store = new FakeStore();
        var registration = new StartupRegistration(store);
        Check(registration.Initialize() && store.Preference == true && store.EntryExists, "First normal launch registers startup once");
        Check(!registration.SetEnabled(false) && store.Preference == false && !store.EntryExists, "Explicit opt-out removes startup entry");
        Check(!registration.Initialize() && store.Ensures == 1, "Relaunch preserves explicit opt-out");
        Check(registration.SetEnabled(true) && store.EntryExists, "Explicit re-enable restores the login entry");
        store.EntryExists = false;
        Check(!registration.Initialize() && store.Preference == false && !store.EntryExists, "Manual login entry removal is an opt-out");
        var legacy = new FakeStore { EntryExists = true, DisabledByWindows = true };
        Check(new StartupRegistration(legacy).Initialize() && legacy.DisabledByWindows, "Legacy shortcut keeps Windows disabled approval unchanged");
        var failed = new FakeStore { FailEnsure = true };
        try { new StartupRegistration(failed).Initialize(); throw new Exception("Failure must surface"); }
        catch (IOException) { count++; }
        Check(failed.Preference is null, "Failed registration does not mark startup as configured");
        var disabled = new FakeStore { Preference = false };
        Check(!new StartupRegistration(disabled).Initialize() && disabled.Ensures == 0, "Disabled setting never invokes registration");
        Check(ReceiverLaunchOptions.Parse([]) is { ManagesStartup: true, Startup: false }, "Normal launch permits first-use startup setup");
        Check(ReceiverLaunchOptions.Parse(["--startup"]) is { Startup: true, BackendArguments.Length: 0 }, "Startup marker is not forwarded to backend");
        Check(ReceiverLaunchOptions.Parse(["--dry-run"]) is { ManagesStartup: false, BackendArguments: ["--dry-run"] }, "Dry-run cannot change login items");
        Check(ReceiverLaunchOptions.Parse(["--startup", "--dry-run"]) is null, "Conflicting launch modes rejected");
        Check(ReceiverLaunchOptions.Parse(["--startup", "--startup"]) is null, "Duplicate startup markers rejected");
        Check(ReceiverLaunchOptions.Parse(["--unknown"]) is null, "Unknown launch option rejected");
        Check(ReceiverLaunchOptions.Parse(["--enable-autostart"]) is { StartupPreference: true }, "Enable script selects native configuration mode");
        Check(ReceiverLaunchOptions.Parse(["--disable-autostart"]) is { StartupPreference: false }, "Disable script selects native configuration mode");
        Check(StartupRegistration.IsRecoverableError(new ArgumentException("Synthetic COM rejection")), "Invalid native startup request is recoverable");
        if (OperatingSystem.IsWindows()) RunWindowsChecks(Check);
        return count;
    }

    [System.Runtime.Versioning.SupportedOSPlatform("windows")]
    private static void RunWindowsChecks(Action<bool, string> check)
    {
        // Production's WinForms entry point is STA. Keep COM tests on that same
        // apartment even though the protocol suite's async Main resumes on MTA.
        System.Runtime.ExceptionServices.ExceptionDispatchInfo? failure = null;
        var thread = new Thread(() =>
        {
            try { RunShortcutChecks(check); }
            catch (Exception error) { failure = System.Runtime.ExceptionServices.ExceptionDispatchInfo.Capture(error); }
        }) { IsBackground = true };
        thread.SetApartmentState(ApartmentState.STA);
        thread.Start();
        if (!thread.Join(TimeSpan.FromSeconds(30))) throw new TimeoutException("Windows shortcut checks did not finish.");
        failure?.Throw();
    }

    [System.Runtime.Versioning.SupportedOSPlatform("windows")]
    private static void RunShortcutChecks(Action<bool, string> Check)
    {
        var temporary = Path.Combine(Path.GetTempPath(), "sofatap-startup-test-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(temporary);
        try
        {
            var executable = Path.Combine(temporary, "测试 folder", "SofaTap.exe");
            // A real installation always has an existing directory and executable.
            // Keep Unicode and spaces in the path; never execute this inert copy.
            Directory.CreateDirectory(Path.GetDirectoryName(executable)!);
            File.Copy(Environment.ProcessPath ?? throw new IOException("Test executable is unavailable."), executable);
            var foreignExecutable = Path.Combine(temporary, "Other.exe");
            File.Copy(executable, foreignExecutable);
            var shortcut = Path.Combine(temporary, "fake Startup", "SofaTap.lnk");
            var preference = Path.Combine(temporary, "fake LocalAppData", "desktop-startup.json");
            // Isolated HKCU keys; the real Run and StartupApproved keys are never touched.
            var registryRoot = @"Software\SofaTapStartupTest-" + Guid.NewGuid().ToString("N");
            var runKey = registryRoot + @"\Run";
            var approvalKey = registryRoot + @"\StartupApproved\StartupFolder";
            WindowsStartupStore Store(string target) => new(target, shortcut, preference, runKey, approvalKey);
            string? RunValue()
            {
                using var key = Microsoft.Win32.Registry.CurrentUser.OpenSubKey(runKey);
                return key?.GetValue(WindowsStartupStore.RunValueName) as string;
            }
            void ResetState()
            {
                if (File.Exists(shortcut)) File.Delete(shortcut);
                if (File.Exists(preference)) File.Delete(preference);
                Microsoft.Win32.Registry.CurrentUser.DeleteSubKeyTree(registryRoot, throwOnMissingSubKey: false);
            }
            try
            {
                var realStore = Store(executable);
                var realRegistration = new StartupRegistration(realStore);
                Check(realRegistration.Initialize() && RunValue() == "\"" + executable + "\" --startup" && !File.Exists(shortcut),
                    "First launch registers a quoted Unicode Run value with the background argument and no Startup-folder shortcut");
                Check(WindowsStartupStore.CommandExecutable(RunValue()!) == executable, "Run value round-trips the full executable path");
                Check(realRegistration.Initialize() && RunValue() == realStore.Command, "Unchanged Run value is kept");
                Check(realStore.ReadPreference() == true, "Startup preference persists atomically");
                Check(!realRegistration.SetEnabled(false) && RunValue() is null && realStore.ReadPreference() == false, "Opt-out removes only the isolated Run value");
                Check(!new StartupRegistration(Store(executable)).Initialize() && RunValue() is null, "Restart reads persisted opt-out");
                File.WriteAllText(preference, "broken json");
                try { realRegistration.Initialize(); throw new Exception("Corrupt preference should fail closed"); }
                catch (System.Text.Json.JsonException) { Check(true, "Corrupt preference is rejected"); }
                Check(RunValue() is null, "Corrupt preferences do not silently re-enable login startup");

                ResetState();
                Store(executable).WriteLegacyShortcut();
                File.WriteAllText(preference, "{\"enabled\":true}");
                Check(new StartupRegistration(Store(executable)).Initialize() && RunValue() == realStore.Command && !File.Exists(shortcut),
                    "Enabled legacy shortcut migrates to the Run value and is removed so the receiver starts once");

                ResetState();
                Store(executable).WriteLegacyShortcut();
                File.WriteAllText(preference, "{\"enabled\":true}");
                using (var approval = Microsoft.Win32.Registry.CurrentUser.CreateSubKey(approvalKey))
                    approval.SetValue("SofaTap.lnk", new byte[] { 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, Microsoft.Win32.RegistryValueKind.Binary);
                Check(new StartupRegistration(Store(executable)).Initialize() && RunValue() is null && File.Exists(shortcut),
                    "Legacy shortcut disabled in Windows Startup Apps is not re-registered elsewhere");

                ResetState();
                var foreign = Store(foreignExecutable);
                foreign.EnsureEntry();
                var foreignValue = RunValue();
                try { realStore.EnsureEntry(); throw new Exception("Foreign Run value must not be overwritten"); }
                catch (IOException) { Check(true, "Foreign Run value operation is rejected"); }
                try { realStore.RemoveEntry(); throw new Exception("Foreign Run value must not be removed"); }
                catch (IOException) { Check(true, "Foreign Run value operation is rejected"); }
                Check(foreignValue is not null && foreignValue == RunValue(), "Foreign Run value preserved on enable and disable");

                ResetState();
                foreign.WriteLegacyShortcut();
                var foreignBytes = File.ReadAllBytes(shortcut);
                try { realStore.EnsureEntry(); throw new Exception("Foreign shortcut must not be migrated"); }
                catch (IOException) { Check(true, "Foreign legacy shortcut is rejected"); }
                Check(foreignBytes.SequenceEqual(File.ReadAllBytes(shortcut)) && RunValue() is null, "Foreign legacy shortcut preserved");
            }
            finally { Microsoft.Win32.Registry.CurrentUser.DeleteSubKeyTree(registryRoot, throwOnMissingSubKey: false); }
        }
        finally { Directory.Delete(temporary, recursive: true); }
    }

    private sealed class FakeStore : IStartupStore
    {
        internal bool? Preference;
        internal int Ensures;
        internal bool FailEnsure;
        internal bool DisabledByWindows;
        public bool EntryExists { get; set; }
        public bool? ReadPreference() => Preference;
        public void WritePreference(bool enabled) => Preference = enabled;
        public void EnsureEntry() { if (FailEnsure) throw new IOException("Synthetic failure"); Ensures++; EntryExists = true; }
        public void RemoveEntry() => EntryExists = false;
    }
}
