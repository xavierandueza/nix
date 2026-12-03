{ lib, ... }:

{
  programs.imv.enable = true;

  # imv-dir opens the whole folder, so arrow keys step through sibling images.
  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "image/png"
      "image/jpeg"
      "image/gif"
      "image/webp"
      "image/bmp"
      "image/tiff"
      "image/svg+xml"
      "image/heif"
      "image/avif"
      "image/jxl"
    ] (_: "imv-dir.desktop");
  };
}
