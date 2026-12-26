using System.Net.Sockets;

namespace SofaTap;

/// <summary>Exit codes the native desktop window can explain without reading raw diagnostics.</summary>
internal static class ReceiverExit
{
    internal const int Failure = 1;
    // Mirrored by BackendProcess.PortUnavailableExitCode in the Windows window.
    internal const int PortUnavailable = 3;

    // Kestrel wraps "address in use" in an IOException, but lets "access denied"
    // escape as a bare SocketException. Windows returns the latter when Hyper-V,
    // WSL or Docker reserved a port range that covers ours for this boot.
    internal static bool IsPortUnavailable(Exception error)
    {
        for (Exception? current = error; current is not null; current = current.InnerException)
            if (current is SocketException { SocketErrorCode: SocketError.AddressAlreadyInUse or SocketError.AccessDenied }) return true;
        return false;
    }
}