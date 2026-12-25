#!/usr/bin/env bash
set -euo pipefail

mkdir -p /run/sshd /root/.ssh /workspace /tmp/job
chmod 700 /root/.ssh

# Generate per-pod SSH host keys on boot (never baked into the image)
ssh-keygen -A >/dev/null 2>&1

# Inject SSH public keys passed by RunPod (Account Settings or --env PUBLIC_KEY)
touch /root/.ssh/authorized_keys
for key_var in "${PUBLIC_KEY:-}" "${SSH_PUBLIC_KEY:-}" "${RUNPOD_SSH_PUBLIC_KEY:-}"; do
  if [[ -n "$key_var" ]]; then
    while IFS= read -r line; do
      line="${line#"${line%%[![:space:]]*}"}"
      line="${line%"${line##*[![:space:]]}"}"
      if [[ -n "$line" ]] && ! grep -qxF "$line" /root/.ssh/authorized_keys; then
        printf '%s\n' "$line" >> /root/.ssh/authorized_keys
      fi
    done <<< "$key_var"
  fi
done
chmod 600 /root/.ssh/authorized_keys

# Export RunPod / NVIDIA / Blender env vars to both login & non-interactive SSH shells
: > /etc/profile.d/runpod_env.sh
: > /root/.ssh/environment
while IFS='=' read -r k v; do
  case "$k" in
    RUNPOD_SSH_PUBLIC_KEY) ;;
    RUNPOD_*|NVIDIA_*|CUDA_*|BLENDER_*|PATH)
      if [[ "$v" != *$'\n'* ]]; then
        printf 'export %s=%q\n' "$k" "$v" >> /etc/profile.d/runpod_env.sh
        printf '%s=%s\n' "$k" "$v" >> /root/.ssh/environment
      fi
      ;;
  esac
done < <(env)
chmod 644 /etc/profile.d/runpod_env.sh
chmod 600 /root/.ssh/environment

echo "[start.sh] $(blender --version | head -n 1) ready. Starting sshd on port 22..."
exec /usr/sbin/sshd -D -e
