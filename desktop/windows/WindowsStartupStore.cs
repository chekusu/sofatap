using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
using System.Text;
using System.Runtime.Versioning;
using System.Text.Json;
using Microsoft.Win32;

namespace SofaTap.Desktop;

// Login startup is the current user's Run value. Earlier releases used
// shell:startup\SofaTap.lnk, but Explorer launches Startup-folder items one
// after another late in sign-in and stops when an earlier item hangs, so a
// stalled unrelated shortcut silently kept the receiver from starting after a
// reboot. Run values are enumerated in an earlier, separate pass.
[SupportedOSPlatform("windows")]
internal sealed class WindowsStartupStore : IStartupStore
{
    internal const string RunValueName = "SofaTap";
    private const string LegacyShortcutName = "SofaTap.lnk";
    private readonly string _executable;
    private readonly string _shortcut;
    private readonly string _preference;
    private readonly string _runKey;
    private readonly string _startupFolderApprovalKey;

    internal WindowsStartupStore() : this(
        Environment.ProcessPath ?? throw new IOException("Executable path is unavailable."),
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Startup, Environment.SpecialFolderOption.DoNotVerify), LegacyShortcutName),
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData, Environment.SpecialFolderOption.DoNotVerify), "SofaTap", "desktop-startup.json"),
        @"Software\Microsoft\Windows\CurrentVersion\Run",
        @"Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder") { }

    // Explicit paths are used by isolated tests; never point them at user Startup
    // or the real Run key. Registry paths are relative to HKEY_CURRENT_USER.
    internal WindowsStartupStore(string executable, string shortcut, string preference, string runKey, string startupFolderApprovalKey)
    {
        if (!Path.IsPathFullyQualified(executable) || !Path.IsPathFullyQualified(shortcut) || !Path.IsPathFullyQualified(preference) ||
            string.IsNullOrWhiteSpace(runKey) || string.IsNullOrWhiteSpace(startupFolderApprovalKey))
            throw new IOException("Windows startup paths are unavailable.");
        _executable = executable;
        _shortcut = shortcut;
        _preference = preference;
        _runKey = runKey;
        _startupFolderApprovalKey = startupFolderApprovalKey;
    }

    internal string Command => "\"" + _executable + "\" --startup";
    private bool ShortcutExists => File.Exists(_shortcut);
    public bool EntryExists => ReadRunCommand() is not null || ShortcutExists;

    public bool? ReadPreference()
    {
        if (!File.Exists(_preference)) return null;
        using var json = JsonDocument.Parse(File.ReadAllText(_preference));
        return json.RootElement.GetProperty("enabled").GetBoolean();
    }

    public void WritePreference(bool enabled)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(_preference)!);
        var temporary = _preference + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllText(temporary, JsonSerializer.Serialize(new { enabled }));
            File.Move(temporary, _preference, overwrite: true);
        }
        finally { if (File.Exists(temporary)) File.Delete(temporary); }
    }

    public void EnsureEntry()
    {
        var existing = ReadRunCommand();
        if (existing is not null) ValidateOwnership(CommandExecutable(existing));
        if (ShortcutExists)
        {
            ValidateOwnership(ReadShortcut().Target);
            // Windows Startup Apps turned the old shortcut off. Keep that choice
            // exactly where the user made it: refresh the shortcut and never add
            // a second registration that Windows has not been told to block.
            if (existing is null && LegacyShortcutDisabledByWindows()) { EnsureLegacyShortcut(); return; }
        }
        if (!string.Equals(existing, Command, StringComparison.Ordinal))
        {
            using var key = Registry.CurrentUser.CreateSubKey(_runKey, writable: true)
                ?? throw new IOException("Windows startup settings are unavailable.");
            // Never write StartupApproved: Windows Startup Apps keeps its own on/off.
            key.SetValue(RunValueName, Command, RegistryValueKind.String);
        }
        if (!string.Equals(ReadRunCommand(), Command, StringComparison.Ordinal))
            throw new IOException("Windows did not save the expected startup entry.");
        // The Run value now starts the receiver; a leftover shortcut would start it twice.
        if (ShortcutExists) File.Delete(_shortcut);
    }

    public void RemoveEntry()
    {
        var existing = ReadRunCommand();
        if (existing is not null) ValidateOwnership(CommandExecutable(existing));
        if (ShortcutExists) ValidateOwnership(ReadShortcut().Target);
        if (existing is not null)
        {
            using var key = Registry.CurrentUser.OpenSubKey(_runKey, writable: true);
            key?.DeleteValue(RunValueName, throwOnMissingValue: false);
        }
        if (ShortcutExists) File.Delete(_shortcut);
    }

    internal string? ReadRunCommand()
    {
        using var key = Registry.CurrentUser.OpenSubKey(_runKey, writable: false);
        return key?.GetValue(RunValueName, null, RegistryValueOptions.DoNotExpandEnvironmentNames) switch
        {
            null => null,
            string text => text,
            _ => throw new IOException("The Sofatap startup entry has an unexpected type.")
        };
    }

    internal static string CommandExecutable(string command)
    {
        var text = command.Trim();
        if (text.StartsWith('"'))
        {
            var end = text.IndexOf('"', 1);
            return end > 1 ? text[1..end] : throw new IOException("The Sofatap startup entry is malformed.");
        }
        var space = text.IndexOf(' ');
        return space < 0 ? text : text[..space];
    }

    // StartupApproved data starts with a flags byte; an odd value means Windows
    // Startup Apps or Task Manager disabled the item. Read only, never written.
    private bool LegacyShortcutDisabledByWindows()
    {
        using var key = Registry.CurrentUser.OpenSubKey(_startupFolderApprovalKey, writable: false);
        return key?.GetValue(LegacyShortcutName) is byte[] { Length: > 0 } data && (data[0] & 1) == 1;
    }

    private void EnsureLegacyShortcut()
    {
        WithShortcut((link, file) =>
        {
            var existing = ReadShortcut(link);
            var directory = Path.GetDirectoryName(_executable)!;
            if (string.Equals(existing.Target, _executable, StringComparison.OrdinalIgnoreCase) &&
                existing.Arguments == "--startup" && string.Equals(existing.WorkingDirectory, directory, StringComparison.OrdinalIgnoreCase)) return;
            link.SetPath(_executable);
            link.SetArguments("--startup");
            link.SetWorkingDirectory(directory);
            link.SetDescription("Sofatap iPhone remote receiver");
            link.SetIconLocation(_executable, 0);
            file.Save(_shortcut, true);
        });
    }

    // Writes a shortcut the way releases before the Run value did. Tests use it
    // to build the legacy state that EnsureEntry migrates.
    internal void WriteLegacyShortcut()
    {
        Directory.CreateDirectory(Path.GetDirectoryName(_shortcut)!);
        WithShortcut((link, file) =>
        {
            link.SetPath(_executable);
            link.SetArguments("--startup");
            link.SetWorkingDirectory(Path.GetDirectoryName(_executable)!);
            file.Save(_shortcut, true);
        });
    }

    internal ShortcutMetadata ReadShortcut()
    {
        ShortcutMetadata? metadata = null;
        WithShortcut((link, _) => metadata = ReadShortcut(link));
        return metadata!;
    }

    private static ShortcutMetadata ReadShortcut(IShellLinkW link)
    {
        var target = new StringBuilder(32768);
        var arguments = new StringBuilder(32768);
        var directory = new StringBuilder(32768);
        link.GetPath(target, target.Capacity, IntPtr.Zero, 4); // SLGP_RAWPATH, never resolve or launch.
        link.GetArguments(arguments, arguments.Capacity);
        link.GetWorkingDirectory(directory, directory.Capacity);
        return new(target.ToString(), arguments.ToString(), directory.ToString());
    }

    private static void ValidateOwnership(string target)
    {
        if (!string.Equals(Path.GetFileName(target), "SofaTap.exe", StringComparison.OrdinalIgnoreCase))
            throw new IOException("The Sofatap startup entry points to another application.");
    }

    private void WithShortcut(Action<IShellLinkW, IPersistFile> action)
    {
        var shellLink = new ShellLink();
        try
        {
            var link = (IShellLinkW)shellLink;
            var file = (IPersistFile)shellLink;
            if (ShortcutExists) file.Load(_shortcut, 0); // STGM_READ; no shell resolution or activation.
            action(link, file);
        }
        finally { Marshal.FinalReleaseComObject(shellLink); }
    }


    internal sealed record ShortcutMetadata(string Target, string Arguments, string WorkingDirectory);

    // IShellLinkW vtable order is defined by shobjidl_core.h. Use the Unicode
    // interface directly instead of WScript's IDispatch/dynamic property setter.
    // https://learn.microsoft.com/windows/win32/api/shobjidl_core/nn-shobjidl_core-ishelllinkw
    [ComImport, Guid("00021401-0000-0000-C000-000000000046")]
    private class ShellLink { }

    [ComImport, Guid("000214F9-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IShellLinkW
    {
        void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder path, int capacity, IntPtr findData, uint flags);
        void GetIDList(out IntPtr itemIdList);
        void SetIDList(IntPtr itemIdList);
        void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder description, int capacity);
        void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string description);
        void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder directory, int capacity);
        void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string directory);
        void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder arguments, int capacity);
        void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string arguments);
        void GetHotkey(out ushort hotkey);
        void SetHotkey(ushort hotkey);
        void GetShowCmd(out int showCommand);
        void SetShowCmd(int showCommand);
        void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder iconPath, int capacity, out int iconIndex);
        void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string iconPath, int iconIndex);
        void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string relativePath, uint reserved);
        void Resolve(IntPtr window, uint flags);
        void SetPath([MarshalAs(UnmanagedType.LPWStr)] string path);
    }
}
