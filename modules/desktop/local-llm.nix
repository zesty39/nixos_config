{
  services.llama-cpp = {
    enable = true;
    settings = {
      host = "127.0.0.1";
      port = 18080;
      ctx-size = 4096;
      parallel = 1;
      threads = 6;
      reasoning = "off";
      no-mmproj = true;
      no-webui = true;
    };
  };
}
