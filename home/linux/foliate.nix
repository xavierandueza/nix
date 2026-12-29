{ lib, ... }:

{
  programs.foliate.enable = true;

  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "application/epub+zip"
      "application/x-mobipocket-ebook"
      "application/vnd.amazon.mobi8-ebook"
      "application/x-fictionbook+xml"
    ] (_: "com.github.johnfactotum.Foliate.desktop");
  };
}
