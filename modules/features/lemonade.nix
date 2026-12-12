_: {
  # Lemonade Server (github.com/lemonade-sdk/lemonade): local LLM server with an
  # OpenAI-compatible API + web UI at http://localhost:13305.
  # Not in nixpkgs (nixpkgs' `lemonade` is an unrelated clipboard tool), so this
  # runs the official container image, one of upstream's supported Linux installs.
  # The NVIDIA GPU is passed in through the container toolkit (CDI) and used via
  # llama.cpp's Vulkan backend.
  #
  #   update:  docker pull ghcr.io/lemonade-sdk/lemonade-server:latest
  #            sudo systemctl restart docker-lemonade-server
  #   logs:    journalctl -u docker-lemonade-server
  #   cli:     docker exec -it lemonade-server lemonade --help
  flake.nixosModules.lemonade = {...}: {
    hardware.nvidia-container-toolkit.enable = true;

    virtualisation.oci-containers = {
      backend = "docker";
      containers.lemonade-server = {
        image = "ghcr.io/lemonade-sdk/lemonade-server:latest";
        # loopback only: the API has no authentication
        ports = ["127.0.0.1:13305:13305"];
        volumes = [
          "lemonade-cache:/opt/lemonade/.cache/huggingface"
          "lemonade-llama:/opt/lemonade/llama"
          "lemonade-data:/opt/lemonade/.cache/lemonade"
          "lemonade-config:/opt/lemonade/.config/lemonade"
        ];
        environment = {
          NVIDIA_DRIVER_CAPABILITIES = "all"; # graphics = Vulkan ICD
        };
        extraOptions = ["--device=nvidia.com/gpu=all"];
      };
    };
  };
}
