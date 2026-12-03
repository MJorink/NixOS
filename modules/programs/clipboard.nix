{
  flake.modules.nixos.clipboard =
    { pkgs, lib, ... }:
    let
      # GNOME's mutter has no (wlr|ext)-data-control protocol, so the real wl-copy and
      # wl-paste open a throwaway window to get keyboard focus on every call. That
      # makes the focused window flicker. These wrappers go through XWayland with
      # xclip instead, and mutter syncs the X selection with the Wayland clipboard.
      # Anything they can't handle (e.g. wl-paste --watch) falls back to wl-clipboard.
      wl-copy = pkgs.writeShellApplication {
        name = "wl-copy";
        runtimeInputs = [ pkgs.xclip pkgs.coreutils ];
        text = ''
          selection=clipboard type="" trim=0 clear=0
          args=("$@")
          while [ $# -gt 0 ]; do
            case "$1" in
              -p | --primary) selection=primary ;;
              -n | --trim-newline) trim=1 ;;
              -c | --clear) clear=1 ;;
              -t | --type) type="$2"; shift ;;
              --type=*) type="''${1#*=}" ;;
              -o | --paste-once | -f | --foreground | --sensitive) ;;
              -s | --seat) shift ;;
              --) shift; break ;;
              -*) exec ${pkgs.wl-clipboard}/bin/wl-copy "''${args[@]}" ;;
              *) break ;;
            esac
            shift
          done

          xargs=(-selection "$selection" -in)
          case "$type" in "" | text/plain* | TEXT | STRING | UTF8_STRING) ;; *) xargs+=(-target "$type") ;; esac

          if [ "$clear" = 1 ]; then
            printf "" | xclip "''${xargs[@]}" >/dev/null 2>&1
            exit 0
          fi

          tmp=$(mktemp)
          trap 'rm -f "$tmp"' EXIT
          if [ $# -gt 0 ]; then printf '%s' "$*" >"$tmp"; else cat >"$tmp"; fi
          if [ "$trim" = 1 ] && [ "$(tail -c1 "$tmp" | od -An -c | tr -d ' ')" = '\n' ]; then
            truncate -s -1 "$tmp"
          fi
          # xclip forks to serve the selection; detach its output so callers don't hang.
          xclip "''${xargs[@]}" <"$tmp" >/dev/null 2>&1
        '';
      };

      wl-paste = pkgs.writeShellApplication {
        name = "wl-paste";
        runtimeInputs = [ pkgs.xclip pkgs.coreutils ];
        text = ''
          selection=clipboard type="" newline=1 list=0
          args=("$@")
          while [ $# -gt 0 ]; do
            case "$1" in
              -p | --primary) selection=primary ;;
              -n | --no-newline) newline=0 ;;
              -l | --list-types) list=1 ;;
              -t | --type) type="$2"; shift ;;
              --type=*) type="''${1#*=}" ;;
              -s | --seat) shift ;;
              *) exec ${pkgs.wl-clipboard}/bin/wl-paste "''${args[@]}" ;;
            esac
            shift
          done

          if [ "$list" = 1 ]; then
            xclip -selection "$selection" -target TARGETS -out
            exit
          fi

          xargs=(-selection "$selection" -out)
          case "$type" in "" | text/plain* | TEXT | STRING | UTF8_STRING) ;; *) xargs+=(-target "$type") ;; esac

          tmp=$(mktemp)
          trap 'rm -f "$tmp"' EXIT
          if ! xclip "''${xargs[@]}" >"$tmp" 2>/dev/null; then
            echo "Nothing is copied" >&2
            exit 1
          fi
          cat "$tmp"
          # Like wl-paste: add a newline to text unless it already ends with one.
          if [ "$newline" = 1 ] && [ -s "$tmp" ] \
            && { [ -z "$type" ] || [[ "$type" == text/* ]] || [[ "$type" == *STRING* ]]; } \
            && [ "$(tail -c1 "$tmp" | od -An -c | tr -d ' ')" != '\n' ]; then
            echo
          fi
        '';
      };
    in
    {
      environment.systemPackages = with pkgs; [
        (lib.hiPrio wl-copy)
        (lib.hiPrio wl-paste)
        wl-clipboard
      ];
    };
}
