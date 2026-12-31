using System;
using System.Drawing;
using System.Threading;
using System.Windows.Forms;

sealed class Progress : Form
{
    readonly Label words = new Label();
    readonly Panel filled = new Panel();
    readonly Panel track = new Panel();
    readonly Action<Action<double>> work;

    public Exception Problem { get; private set; }

    public Progress(string title, string text, Action<Action<double>> work)
    {
        this.work = work;
        AutoScaleDimensions = new SizeF(96, 96);
        AutoScaleMode = AutoScaleMode.Dpi;
        Text = title;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        ClientSize = new Size(420, 150);
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        MinimizeBox = false;
        ControlBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.FromArgb(11, 15, 18);
        ForeColor = Color.FromArgb(241, 240, 237);
        words.Text = text;
        words.Font = new Font("Segoe UI", 12f);
        words.SetBounds(32, 38, 356, 32);
        track.BackColor = Color.FromArgb(36, 41, 44);
        track.SetBounds(32, 88, 356, 6);
        filled.BackColor = Color.FromArgb(236, 194, 99);
        filled.SetBounds(0, 0, 0, 6);
        track.Controls.Add(filled);
        Controls.Add(words);
        Controls.Add(track);
    }

    protected override void OnShown(EventArgs e)
    {
        base.OnShown(e);
        var thread = new Thread(Run);
        thread.SetApartmentState(ApartmentState.STA);
        thread.Start();
    }

    void Run()
    {
        try
        {
            work(Show);
        }
        catch (Exception problem)
        {
            Problem = problem;
        }
        BeginInvoke(new Action(Close));
    }

    void Show(double share)
    {
        BeginInvoke(new Action(() =>
        {
            filled.Width = (int)(track.Width * share);
            filled.Height = track.Height;
        }));
    }
}
