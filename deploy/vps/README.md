# VPS archive runner

The production VPS keeps the checkout at `~/rivernet-archive` and logs at
`~/rivernet-archive-logs`. Both paths can be overridden with
`RIVERNET_ARCHIVE_DIR` and `RIVERNET_LOG_DIR`.

## Requirements

- Python 3.9 or newer
- Git
- `flock` from `util-linux`
- A repository deploy key with write access

## Install

Generate a dedicated deploy key on the VPS and add its public key to the
GitHub repository under **Settings > Deploy keys**, with write access enabled.
Then clone into the preferred home-directory location:

```bash
git clone git@github-rivernet:hhumal/Irrigation-automatic-gauge-archive.git \
  "$HOME/rivernet-archive"
```

Install the schedule:

```bash
cd "$HOME/rivernet-archive"
chmod +x deploy/vps/run_archive.sh deploy/vps/install_cron.sh
./deploy/vps/install_cron.sh
```

The installer replaces only cron entries tagged with
`# rivernet-archive-vps`.

## Manual run

```bash
cd "$HOME/rivernet-archive"
./deploy/vps/run_archive.sh backfill
./deploy/vps/run_archive.sh housekeep
```

The runner refuses to start if the checkout has uncommitted changes. A lock at
`~/.rivernet-archive.lock` prevents backfill and housekeeping from overlapping.

## Schedule

The VPS clock is expected to use UTC:

- Backfill at `01:15` and `13:15` UTC.
- Housekeeping at `02:30` UTC.

The twice-daily backfill keeps the rolling one-minute rainfall data inside the
upstream API's roughly two-day retention window.
