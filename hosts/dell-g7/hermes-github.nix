{ pkgs, keyPath }:
let
  repo = "bkjn2040/nixos-config";
  appId = "6065112";
  installationId = "189179524";
  credentials = pkgs.writeShellApplication {
    name = "hermes-nixos-github-credential";
    runtimeInputs = with pkgs; [ coreutils curl jq openssl ];
    text = ''
      set +x
      b64url() { base64 -w0 | tr '/+' '_-' | tr -d '='; }
      mint() {
        local now header payload sig
        now=$(date +%s)
        header=$(printf '%s' '{"alg":"RS256","typ":"JWT"}' | b64url)
        payload=$(printf '{"iat":%s,"exp":%s,"iss":"${appId}"}' "$((now-60))" "$((now+300))" | b64url)
        sig=$(printf '%s' "$header.$payload" | openssl dgst -sha256 -sign ${pkgs.lib.escapeShellArg keyPath} | b64url)
        printf 'header = "Authorization: Bearer %s.%s.%s"\n' "$header" "$payload" "$sig" |
          curl -q --config - --silent --show-error --fail --max-time 20 \
            -H 'Accept: application/vnd.github+json' -H 'Content-Type: application/json' \
            --data '{"repositories":["nixos-config"],"permissions":{"contents":"write","pull_requests":"write"}}' \
            'https://api.github.com/app/installations/${installationId}/access_tokens' |
          jq -er '.token | strings | select(length > 0)'
      }
      case "''${1:-}" in
        gh)
          shift
          GH_TOKEN=$(mint)
          export GH_TOKEN
          export GH_HOST=github.com GH_REPO=${repo}
          exec ${pkgs.lib.getExe pkgs.gh} "$@"
          ;;
        get)
          protocol="" host="" path=""
          while IFS='=' read -r key value && [[ -n "$key" ]]; do
            case "$key" in
              protocol) protocol=$value ;;
              host) host=$value ;;
              path) path=$value ;;
            esac
          done
          [[ "$protocol" == https && "$host" == github.com ]] || exit 0
          [[ "$path" == ${repo}.git || "$path" == ${repo} ]] || exit 0
          token=$(mint)
          printf 'username=x-access-token\npassword=%s\n' "$token"
          ;;
        store|erase) : ;;
        *) exit 2 ;;
      esac
    '';
  };
in
pkgs.writeShellApplication {
  name = "hermes-nixos-github";
  text = ''
    case "''${1:-}" in
      git)
        shift
        export GIT_TERMINAL_PROMPT=0
        exec ${pkgs.lib.getExe pkgs.git} \
          -c credential.helper= \
          -c credential.helper=${pkgs.lib.getExe credentials} \
          -c credential.useHttpPath=true "$@"
        ;;
      gh)
        exec ${pkgs.lib.getExe credentials} "$@"
        ;;
      *) printf 'Usage: hermes-nixos-github {git|gh} ...\n' >&2; exit 2 ;;
    esac
  '';
}
