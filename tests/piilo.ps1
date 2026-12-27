# Starts a program on a separate, invisible Windows desktop: its window is never shown and cannot take the keyboard.
# Usage: . piilo.ps1; $p = Start-Hidden $exe $arguments. Output does not come back, so give Godot --log-file.
if (-not ("HiddenDesktop" -as [type])) {
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public static class HiddenDesktop {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] struct Startup { public int cb; public string r, desk, title; public int x,y,w,h,cx,cy,fill,flags; public short show, r2; public IntPtr r3, i, o, e; }
  [StructLayout(LayoutKind.Sequential)] struct Info { public IntPtr p, t; public int pid, tid; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern IntPtr CreateDesktop(string n, IntPtr d, IntPtr m, int f, uint a, IntPtr s);
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern bool CreateProcess(string a, StringBuilder c, IntPtr pa, IntPtr ta, bool inh, uint fl, IntPtr env, string dir, ref Startup si, out Info pi);
  static IntPtr desk = IntPtr.Zero;
  public static int Start(string command) {
    if (desk == IntPtr.Zero) desk = CreateDesktop("lankkaripeli", IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
    if (desk == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
    Startup si = new Startup(); si.cb = Marshal.SizeOf(si); si.desk = "WinSta0\\lankkaripeli"; Info pi;
    if (!CreateProcess(null, new StringBuilder(command), IntPtr.Zero, IntPtr.Zero, false, 0x08000000, IntPtr.Zero, null, ref si, out pi)) throw new System.ComponentModel.Win32Exception();
    return pi.pid; } }
"@
}
function Start-Hidden([string]$Exe, [string]$Arguments) { $p = Get-Process -Id ([HiddenDesktop]::Start("`"$Exe`" $Arguments")); $null = $p.Handle; $p }