/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Orbylis Desktop Project
 */

/* What the computer asks for when it starts: nothing, a boot password or a security chip PIN, and a boot menu
 * password. Everything is off unless chosen here. */
public class StartupDialog : Granite.Dialog {
    private const int MINIMUM_LENGTH = 4;

    public bool pin_offered { get; construct; }
    public string? initial_pin { private get; construct; }

    // Read after ask () returns true
    public string? boot_password { get; private set; }
    public string? menu_password { get; private set; }
    public string? tpm_pin { get; private set; }

    internal Gtk.DropDown require;
    internal Gtk.PasswordEntry secret;
    internal Gtk.PasswordEntry secret_again;
    internal Gtk.CheckButton menu_check;
    internal Gtk.PasswordEntry menu_secret;
    internal Gtk.PasswordEntry menu_again;
    internal Gtk.Button apply_button;

    public StartupDialog (bool pin_offered, string? initial_pin) {
        Object (pin_offered: pin_offered, initial_pin: initial_pin);
    }

    construct {
        title = _("Starting the Computer");
        default_width = 440;

        string[] choices = { _("Nothing"), _("Boot password") };
        if (pin_offered) {
            choices += _("Security chip PIN");
        }

        require = new Gtk.DropDown.from_strings (choices);
        var require_label = new Granite.HeaderLabel (_("Require to Start")) {
            mnemonic_widget = require
        };

        var require_note = new Gtk.Label ("") {
            wrap = true,
            xalign = 0
        };
        require_note.add_css_class (Granite.CssClass.DIM);
        require_note.add_css_class (Granite.CssClass.SMALL);

        secret = new Gtk.PasswordEntry () { show_peek_icon = true };
        secret_again = new Gtk.PasswordEntry () { placeholder_text = _("Type it again") };
        var secret_box = new Gtk.Box (VERTICAL, 6);
        secret_box.append (secret);
        secret_box.append (secret_again);

        menu_check = new Gtk.CheckButton.with_label (_("Boot menu password, to change how the computer starts"));
        menu_secret = new Gtk.PasswordEntry () { placeholder_text = _("Boot menu password"), show_peek_icon = true };
        menu_again = new Gtk.PasswordEntry () { placeholder_text = _("Type it again") };
        var menu_box = new Gtk.Box (VERTICAL, 6);
        menu_box.append (new Gtk.Label (_("In the boot menu, enter the name “admin”.")) { wrap = true, xalign = 0 });
        menu_box.append (menu_secret);
        menu_box.append (menu_again);

        var limits = new Gtk.Label (_("With a boot password or PIN, the computer does not come back by itself after a restart. Boot passwords can be removed by someone who starts it from a USB stick; only a security chip PIN protects the drive against that.")) {
            wrap = true,
            xalign = 0
        };
        limits.add_css_class (Granite.CssClass.DIM);
        limits.add_css_class (Granite.CssClass.SMALL);

        var box = new Gtk.Box (VERTICAL, 6) {
            margin_start = 12,
            margin_end = 12
        };
        box.append (require_label);
        box.append (require);
        box.append (require_note);
        box.append (secret_box);
        box.append (menu_check);
        box.append (menu_box);
        box.append (limits);
        get_content_area ().append (box);

        add_button (_("Cancel"), Gtk.ResponseType.CANCEL);
        apply_button = (Gtk.Button) add_button (_("Apply"), Gtk.ResponseType.APPLY);
        apply_button.add_css_class (Granite.CssClass.SUGGESTED);

        unowned var configuration = Configuration.get_default ();
        if (initial_pin != null && pin_offered) {
            require.selected = 2;
            secret.text = secret_again.text = initial_pin;
        } else if (configuration.boot_password != null) {
            require.selected = 1;
            secret.text = secret_again.text = configuration.boot_password;
        }

        if (configuration.menu_password != null) {
            menu_check.active = true;
            menu_secret.text = menu_again.text = configuration.menu_password;
        }

        require.notify["selected"].connect (() => {
            secret.text = secret_again.text = "";
            update (require_note, secret_box, menu_box);
        });
        menu_check.toggled.connect (() => update (require_note, secret_box, menu_box));
        foreach (unowned var entry in new Gtk.PasswordEntry[] { secret, secret_again, menu_secret, menu_again }) {
            entry.changed.connect (() => update (require_note, secret_box, menu_box));
        }

        update (require_note, secret_box, menu_box);
    }

    // The boot loader reads the keyboard as US English and types nothing beyond ASCII
    private static bool usable_at_boot (string password) {
        return Regex.match_simple ("\\A[ -~]{4,}\\z", password);
    }

    private void update (Gtk.Label note, Gtk.Box secret_box, Gtk.Box menu_box) {
        secret_box.visible = require.selected != 0;
        menu_box.visible = menu_check.active;

        var secret_good = true;
        switch (require.selected) {
            case 1:
                secret.placeholder_text = _("Boot password");
                note.label = _("Asked before anything starts, with the name “boot”. The boot loader reads the keyboard as US English.");
                secret_good = usable_at_boot (secret.text) && secret.text == secret_again.text;
                break;
            case 2:
                secret.placeholder_text = _("PIN");
                note.label = _("The security chip unlocks the drive only with the PIN, and makes you wait after too many wrong tries.");
                secret_good = secret.text.char_count () >= MINIMUM_LENGTH && secret.text == secret_again.text;
                break;
            default:
                note.label = "";
                break;
        }

        var menu_good = !menu_check.active || (usable_at_boot (menu_secret.text) && menu_secret.text == menu_again.text);
        apply_button.sensitive = secret_good && menu_good;
    }

    public async bool ask () {
        var accepted = false;
        ulong handler = 0;
        handler = response.connect ((id) => {
            accepted = id == Gtk.ResponseType.APPLY;
            disconnect (handler);
            Idle.add (ask.callback);
        });
        present ();
        yield;

        if (accepted) {
            boot_password = require.selected == 1 ? secret.text : null;
            tpm_pin = require.selected == 2 ? secret.text : null;
            menu_password = menu_check.active ? menu_secret.text : null;
        }

        destroy ();
        return accepted;
    }
}
