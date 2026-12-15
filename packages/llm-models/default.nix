{ fetchurl }:

let
  qwen =
    {
      size,
      quant,
      hash,
      modelScopeRev,
      hfRev,
    }:
    let
      file = "Qwen3.5-${size}-${quant}.gguf";
      repo = "unsloth/Qwen3.5-${size}-GGUF";
    in
    fetchurl {
      name = file;
      urls = [
        "https://modelscope.cn/models/${repo}/resolve/${modelScopeRev}/${file}"
        "https://huggingface.co/${repo}/resolve/${hfRev}/${file}"
      ];
      inherit hash;
      curlOpts = "--retry 0 --connect-timeout 15 --speed-limit 1024 --speed-time 30";
    };
in
{
  qwen3_5-0_8b = qwen {
    size = "0.8B";
    quant = "Q8_0";
    hash = "sha256-CtiF/9S7Ai/E8NM6Mwj6EI74YTFZ07OmfiOrygVremw=";
    modelScopeRev = "88467eb7c8e3b6e7894c794f373050d4dbc6ae8a";
    hfRev = "6ab461498e2023f6e3c1baea90a8f0fe38ab64d0";
  };
  qwen3_5-2b = qwen {
    size = "2B";
    quant = "Q8_0";
    hash = "sha256-GwSsuoJIF1VPTOI2ObyElf9wRTuPywR5AMcxUhAh8sE=";
    modelScopeRev = "90057e31161eb95cc0bc1413c4f53b44de9b49c8";
    hfRev = "f6d5376be1edb4d416d56da11e5397a961aca8ae";
  };
  qwen3_5-4b = qwen {
    size = "4B";
    quant = "Q4_K_M";
    hash = "sha256-AP55hv9fa0Y+YkVYIRRgSdtvkxNgOTinCADR+2nvEaQ=";
    modelScopeRev = "167b4afc359863325cb4164418c715421b4e9118";
    hfRev = "e87f176479d0855a907a41277aca2f8ee7a09523";
  };
}
