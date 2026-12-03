{ pkgs, ... }:

{
  home.packages = [ pkgs.nautilus ];

  # GUI handler for "show in folder" and drag-and-drop; yazi is on SUPER + SHIFT + E.
  xdg.mimeApps = {
    enable = true;
    defaultApplications."inode/directory" = "org.gnome.Nautilus.desktop";
  };
}
