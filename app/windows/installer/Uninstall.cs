using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Windows.Forms;

static class Uninstall
{
    const string From = "/dari";

    [STAThread]
    static int Main(string[] args)
    {
        var quiet = Common.Quiet(args);
        var place = Array.IndexOf(args, From);
        if (place < 0) return HandOver(quiet);
        return Remove(args[place + 1], quiet);
    }

    static int HandOver(bool quiet)
    {
        if (!quiet && !Agreed()) return 0;
        var own = Assembly.GetExecutingAssembly().Location;
        var copy = Path.Combine(Path.GetTempPath(), "kolektaku-copot-" + Guid.NewGuid().ToString("N") + ".exe");
        File.Copy(own, copy);
        var words = From + " " + Common.Quoted(Path.GetDirectoryName(own)) + (quiet ? " /senyap" : "");
        Process.Start(new ProcessStartInfo(copy, words) { UseShellExecute = false, WorkingDirectory = Path.GetTempPath() });
        return 0;
    }

    static bool Agreed()
    {
        return MessageBox.Show(
            "Copot Kolektaku dari komputer ini?\n\nRiwayat, koleksi, dan unduhanmu tidak ikut dihapus.",
            "Kolektaku", MessageBoxButtons.OKCancel, MessageBoxIcon.Question) == DialogResult.OK;
    }

    static int Remove(string folder, bool quiet)
    {
        try
        {
            if (!Common.CloseApp(folder))
                throw new IOException("Kolektaku masih terbuka. Tutup dulu, lalu copot lagi.");
            WaitForOwner(folder);
            Common.RemoveListed(folder);
            Common.RemoveShortcuts();
            Common.Unregister();
        }
        catch (Exception problem)
        {
            if (!quiet)
                MessageBox.Show(problem.Message, "Kolektaku", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return 1;
        }
        if (!quiet)
            MessageBox.Show("Kolektaku sudah dicopot.", "Kolektaku", MessageBoxButtons.OK, MessageBoxIcon.Information);
        return 0;
    }

    static void WaitForOwner(string folder)
    {
        var owner = Path.GetFileNameWithoutExtension(Common.UninstallerFile);
        foreach (var one in Process.GetProcessesByName(owner)) one.WaitForExit(5000);
    }
}
