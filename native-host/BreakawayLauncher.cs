using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

internal static class BreakawayLauncher
{
    private const uint CREATE_NEW_CONSOLE = 0x00000010;
    private const uint CREATE_BREAKAWAY_FROM_JOB = 0x01000000;

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct STARTUPINFO
    {
        public int cb;
        public string? lpReserved;
        public string? lpDesktop;
        public string? lpTitle;
        public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
        public short wShowWindow, cbReserved2;
        public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct PROCESS_INFORMATION
    {
        public IntPtr hProcess, hThread;
        public int dwProcessId, dwThreadId;
    }

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern bool CreateProcessW(string? app, StringBuilder cmd, IntPtr pa, IntPtr ta,
        bool inherit, uint flags, IntPtr env, string? cwd, ref STARTUPINFO si, out PROCESS_INFORMATION pi);

    [DllImport("kernel32.dll")]
    private static extern bool CloseHandle(IntPtr h);

    public static void Launch(string batPath, string safeUrl)
    {
        string comspec = Environment.GetEnvironmentVariable("ComSpec") ?? "cmd.exe";
        string cmdLine = "\"" + comspec + "\" /d /c \"\"" + batPath + "\" \"" + safeUrl + "\"\"";

        var si = new STARTUPINFO { cb = Marshal.SizeOf<STARTUPINFO>() };
        bool ok = CreateProcessW(comspec, new StringBuilder(cmdLine), IntPtr.Zero, IntPtr.Zero,
            false, CREATE_NEW_CONSOLE | CREATE_BREAKAWAY_FROM_JOB, IntPtr.Zero, null, ref si, out var pi);
        if (!ok)
            throw new Win32Exception(Marshal.GetLastWin32Error(), "Could not launch batch file");

        CloseHandle(pi.hProcess);
        CloseHandle(pi.hThread);
    }
}
