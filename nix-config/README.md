<!-- markdownlint-disable MD013 -->

# Nix Setup

This guide provides instructions for setting up Nix, enabling experimental features, and installing Home Manager on both non-NixOS Linux and macOS systems. Nix is a powerful package manager for Linux and other Unix systems that makes package management reliable and reproducible. Home Manager is a tool that allows you to manage your user environment using the Nix package manager.

## Nix Installation

- For non-NixOS Linux system:

  ```sh
  sh <(curl -L https://nixos.org/nix/install) --daemon
  ```

- For macOS system:

  ```sh
  sh <(curl -L https://nixos.org/nix/install)
  ```

## Enable Flakes

Add following line to [`~/.config/nix/nix.conf`](../nix/nix.conf):

```conf
experimental-features = nix-command flakes
```

## Install Home Manager

```sh
nix-channel --add https://github.com/nix-community/home-manager/archive/master.tar.gz home-manager
nix-channel --update
```

### For Standalone

For standalone installation, e.g. on non-NixOS Linux system, run the following command to install Home Manager:

```sh
nix-shell '<home-manager>' -A install
```

## Switch Configuration

### For non-NixOS Linux System

```sh
home-manager switch --flake .
```

### For NixOS `mediahub`

The [media module](hosts/mediahub/media.nix) runs Jellyfin, Radarr, Sonarr, Bazarr (subtitles), Prowlarr (indexer management), qBittorrent (downloads), and FlareSolverr (Cloudflare challenge handling) as native services. [Dispatcharr](hosts/mediahub/dispatcharr.nix) runs in its upstream all-in-one Docker container for IPTV and guide management. The web UIs are reachable from the IPv4 LAN (`192.168.1.0/24`) or authorized NetBird peers on `wt0`. Jellyfin discovery (UDP 7359) is LAN-only. No router port forwarding is needed.

From this directory on `mediahub`, apply the configuration:

```sh
sudo nixos-rebuild switch --flake .#mediahub
```

Use `hostname -I` to find the LAN IP, then open these URLs from a device on the same network:

| Service | URL | Media folder |
| --- | --- | --- |
| Jellyfin | `http://<mediahub-LAN-IP>:8096` | Movies and TV library folders below |
| Radarr | `http://<mediahub-LAN-IP>:7878` | `/srv/media/movies` |
| Sonarr | `http://<mediahub-LAN-IP>:8989` | `/srv/media/tv` |
| Bazarr | `http://<mediahub-LAN-IP>:6767` | Subtitles alongside files in `/srv/media/tv` and `/srv/media/movies` |
| Prowlarr | `http://<mediahub-LAN-IP>:9696` | No media access needed |
| qBittorrent | `http://<mediahub-LAN-IP>:8080` | `/srv/media/downloads` |
| Dispatcharr | `http://<mediahub-LAN-IP>:9191` | Docker volume `dispatcharr_data` mounted at `/data` |

1. Put an existing movie or episode in the corresponding folder. The folders are created automatically on the local disk, owned by your login user with the shared `media` group. Log out and back in after activation to pick up group membership. Copied files must be group-readable, and subdirectories group-readable/traversable (`chmod -R g+rX /srv/media`). Copy rather than move files from your home directory so they inherit the `media` group.
2. Complete Jellyfin's web setup, create a password-protected user, and add **Movies** and **Shows** libraries pointing to those folders. Keep remote access disabled for this LAN test.
3. In your TV's Jellyfin app, connect to `http://<mediahub-LAN-IP>:8096` and sign in. Enter the URL manually if discovery does not work. This setup uses a Jellyfin client, not DLNA.
4. Complete Radarr/Sonarr setup with authentication enabled and select the root folders above. Keep downloads separate from these library folders.

#### Live TV with Dispatcharr

On first use, open Dispatcharr from the LAN and create the admin account. Add your IPTV playlist and XMLTV guide in the UI so provider credentials stay out of Git and the Nix store. To use the channels in Jellyfin, add Dispatcharr’s M3U output as a **Live TV → Tuner Device** and its XMLTV output as a guide provider.

Caddy serves port `9191` and forwards requests to the container on `127.0.0.1:19191`. Container replacements reuse `dispatcharr_data`; back up that volume before upgrading the image.

#### Connect indexers and downloads

These are one-time Web UI settings; credentials and API keys stay out of the Nix configuration.

1. **qBittorrent:** sign in as `admin` with the temporary password shown by `sudo journalctl -u qbittorrent -b`. Immediately set a permanent password under **Settings → Web UI**. Leave authentication enabled, including for localhost.
   - Under **Downloads**, set the default save path to `/srv/media/downloads` and enable **Keep incomplete torrents in** `/srv/media/downloads/incomplete`.
   - Create category `radarr` with save path `/srv/media/downloads/movies` and category `sonarr` with save path `/srv/media/downloads/tv`. Set default torrent management to **Automatic** so category paths apply.
   - Under **Connection**, disable **Use UPnP / NAT-PMP port forwarding from my router**. Inbound peer ports are not opened by this configuration; outbound downloading works, but peer connectivity/seeding may be limited. There is no VPN or kill switch: peers see your normal Internet IP.
2. **Radarr and Sonarr → Settings → Download Clients:** add **qBittorrent**, host `127.0.0.1`, port `8080`, SSL off, and the credentials you just set. Use category `radarr` in Radarr and `sonarr` in Sonarr. Test and save each connection; leave **Completed Download Handling** enabled.
3. **Prowlarr:** configure authentication, then add and test your torrent indexers under **Indexers**. Choose torrent indexers rather than Usenet indexers for this qBittorrent-only setup.
4. **Prowlarr → Settings → Apps:** add Radarr and Sonarr with **Full Sync**. Use `http://127.0.0.1:9696` as the **Prowlarr Server**, and `http://127.0.0.1:7878` / `http://127.0.0.1:8989` as the respective **Application Server**. Copy each application's API key from its **Settings → General → Security**, then test, save, and sync the indexers. Prowlarr does not sync download clients; those connections are configured in step 2.

All services see the same paths, so no remote path mappings are needed. Keep **Use Hardlinks instead of Copy** enabled in Radarr/Sonarr's advanced media management settings: downloads and libraries share a filesystem, allowing imports while qBittorrent continues seeding. Add a movie/show in Radarr/Sonarr and search to test the flow; Jellyfin should scan the library folders, not `/srv/media/downloads`.

App settings/databases persist under `/var/lib/jellyfin`, `/var/lib/radarr`, `/var/lib/sonarr`, `/var/lib/bazarr`, `/var/lib/prowlarr`, and `/var/lib/qBittorrent`. qBittorrent settings are deliberately managed through its Web UI: the pinned NixOS module's `serverConfig` would replace them on every service start. Hardware transcoding is left at Jellyfin's defaults. Do not expose these HTTP ports to the Internet.

#### English and Turkish subtitles with Bazarr

Bazarr connects directly to Sonarr/Radarr, not Prowlarr or qBittorrent. It only manages episodes/movies imported into those libraries; files known only to Jellyfin are not enough. The Nix configuration enables both connections on localhost, keeps language codes in subtitle filenames, saves downloads alongside media, and schedules missing-subtitle searches every six hours, including unmonitored content. Bazarr shares the `media` group and uses the same `0007` umask as the importers, so it can write subtitles and Jellyfin can read them. No path mappings are needed.

**One-time setup is required after activation**; enabling the service alone does not select languages or subtitle providers:

1. Open Bazarr at `http://<mediahub-LAN-IP>:6767`. Under **Settings → General → Security**, enable authentication and set a username/password before using it from other LAN devices.
2. Under **Settings → Sonarr** and **Settings → Radarr**, enter each app's API key from its **Settings → General → Security**. The hosts/ports are already `127.0.0.1:8989` and `127.0.0.1:7878`; leave SSL off and path mappings empty. Test and save both connections. Keep tag/type exclusions empty and monitored-only sync options disabled if every library item should get subtitles.
3. Under **Settings → Languages**, enable **English** and **Turkish**, then create one language profile named **English + Turkish**:
   - Add both **English (`en`)** and **Turkish (`tr`)** to this same profile.
   - Leave **Forced** off for both: forced subtitles only cover selected dialogue, not the full episode. Leave **Exclude Audio** off so English audio does not suppress English subtitles (and likewise for Turkish).
   - Leave **Cutoff** unset/None. Selecting either language as the cutoff lets Bazarr stop after finding just that language, rather than requiring both.
   - Enable the **Series** and **Movies Default Settings** and choose **English + Turkish** for each. This covers newly added titles only.
4. After the initial library sync, use **Series → Mass Edit**, select **all** existing series (including other pages), assign **English + Turkish**, and save. Repeat for **Movies**. Verify that existing titles now show this profile; default settings alone do not backfill it.
5. Under **Settings → Providers**, add and test subtitle providers with English/Turkish coverage, such as **OpenSubtitles.com**, and enter any required account credentials. Multiple providers improve coverage. Prowlarr's indexers/FlareSolverr do not supply these subtitles. Keep API keys and provider passwords in Bazarr, never in Git or Nix expressions (which are copied into the world-readable Nix store).
6. Under **System → Tasks**, run the subtitle indexing and missing-subtitle search tasks for series/movies, or search from **Wanted**. Check a downloaded episode: each language should either have an existing embedded track or a sidecar such as `Episode.en.srt` / `Episode.tr.srt`. Embedded subtitles count by default; disable **Use Embedded Subtitles** under **Settings → Subtitles** if you want separate files even when embedded tracks exist. Refresh Jellyfin's library if new subtitle tracks do not appear.

The settings declared in `media.nix` override corresponding Web UI values on service startup; language profiles, default-profile choices, providers, and credentials remain persistent under `/var/lib/bazarr`. Bazarr searches on new imports and retries missing subtitles on its schedule. Default adaptive searching backs off repeated failures to reduce provider load, so not every old episode is retried every six hours. Check **Wanted** and **System → Providers** for missing languages, throttling, or authentication failures.

**Both languages are the target, not a guarantee:** a matching subtitle must exist on a working provider, and quotas or release mismatches can delay downloads. This does not block playback until both languages are ready or generate/translate missing subtitles. See the [Bazarr setup guide](https://wiki.bazarr.media/Getting-Started/Setup-Guide/) for UI details.

#### Cloudflare-protected indexers

FlareSolverr is available to Prowlarr at `http://127.0.0.1:8191`; its port is not opened in the firewall.

1. In **Prowlarr → Settings → Indexer Proxies → + → FlareSolverr**, set **Name** to `FlareSolverr`, **Host** to `http://127.0.0.1:8191`, and **Tags** to `cloudflare`. Test and save.
2. Edit the affected indexer, add the same `cloudflare` tag, then test and save. Matching tags are required; Prowlarr uses the proxy when it detects Cloudflare protection.

FlareSolverr runs a browser and uses additional memory. It cannot reliably solve every challenge or CAPTCHA; if testing still fails, try another supported indexer.

To check service status:

```sh
systemctl status jellyfin radarr sonarr bazarr prowlarr qbittorrent flaresolverr docker-dispatcharr caddy
sudo journalctl -u docker-dispatcharr -u caddy -b   # Dispatcharr startup and proxy logs
```

### For macOS System

The Home Manager configuration is managed by `darwin-rebuild`. To switch configuration, run the following command:

```sh
darwin-rebuild switch --flake .
```
