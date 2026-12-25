using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

internal static class Launcher
{
    private const string ResourceName = "shutdown_timer.ps1";

    [STAThread]
    private static void Main()
    {
        try
        {
            string dir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "ShutdownTimer");
            Directory.CreateDirectory(dir);
            string script = Path.Combine(dir, ResourceName);

            using (Stream src = Assembly.GetExecutingAssembly().GetManifestResourceStream(ResourceName))
            {
                if (src == null)
                {
                    MessageBox.Show("Embedded script not found.", "Shutdown Timer");
                    return;
                }
                using (FileStream dst = new FileStream(script, FileMode.Create, FileAccess.Write, FileShare.None))
                {
                    src.CopyTo(dst);
                }
            }

            ProcessStartInfo psi = new ProcessStartInfo(
                "powershell.exe",
                "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script + "\"");
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            Process.Start(psi);
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "Shutdown Timer");
        }
    }
}
