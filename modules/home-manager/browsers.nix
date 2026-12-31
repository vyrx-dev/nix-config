{...}: {
  # Keep the packaged desktop entry's absolute Exec from bypassing the wrapper.
  xdg.desktopEntries."brave-origin" = {
    name = "Brave Origin";
    exec = "brave-origin %U";
    icon = "brave-origin";
    categories = ["Network" "WebBrowser"];
    settings = {
      StartupWMClass = "brave-origin";
    };
  };
}
