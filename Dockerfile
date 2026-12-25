# Lean headless Blender 5.3.1 + CUDA/OptiX + RunPod SSH image (~650 MB compressed)
# Base uses NVIDIA CUDA 12.8.1 runtime-minimal (`base`) so host driver injects libcuda + libnvoptix
FROM nvidia/cuda:12.8.1-base-ubuntu24.04

ARG BLENDER_VERSION=5.3.1
ARG BLENDER_MAJOR=5.3
ARG RUNPODCTL_VERSION=v3.2.0

ENV DEBIAN_FRONTEND=noninteractive \
    BLENDER_VERSION=${BLENDER_VERSION} \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=compute,utility,graphics \
    PATH="/opt/blender:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# 1. Install minimal headless Blender X11/OpenGL/OpenMP libs + SSH + rsync + ffmpeg
RUN apt-get update -qq \
    && apt-get install -y -qq --no-install-recommends \
        ca-certificates \
        curl \
        xz-utils \
        openssh-server \
        rsync \
        ffmpeg \
        python3 \
        libxi6 \
        libxxf86vm1 \
        libxfixes3 \
        libxrender1 \
        libx11-6 \
        libxcursor1 \
        libxrandr2 \
        libxinerama1 \
        libxkbcommon0 \
        libsm6 \
        libxext6 \
        libgl1 \
        libegl1 \
        libglx-mesa0 \
        libgomp1 \
        libfontconfig1 \
        libfreetype6 \
    && rm -rf /var/lib/apt/lists/*

# 2. Install official Blender Linux x64 tarball
RUN mkdir -p /opt \
    && curl -fsSL "https://download.blender.org/release/Blender${BLENDER_MAJOR}/blender-${BLENDER_VERSION}-linux-x64.tar.xz" \
       | tar -xJ -C /opt \
    && mv "/opt/blender-${BLENDER_VERSION}-linux-x64" /opt/blender \
    && ln -sf /opt/blender/blender /usr/local/bin/blender

# 3. Install runpodctl for in-pod TTL self-destruct watchdog
RUN curl -fsSL "https://github.com/runpod/runpodctl/releases/download/${RUNPODCTL_VERSION}/runpodctl-linux-amd64" \
       -o /usr/local/bin/runpodctl \
    && chmod 755 /usr/local/bin/runpodctl

# 4. Configure OpenSSH for RunPod direct-TCP public-key access + non-interactive env propagation
RUN mkdir -p /run/sshd /root/.ssh /workspace /tmp/job \
    && chmod 700 /root/.ssh \
    && sed -i 's/^root:!:/root:*:/' /etc/shadow \
    && printf '%s\n' \
        'Port 22' \
        'PermitRootLogin prohibit-password' \
        'PubkeyAuthentication yes' \
        'PasswordAuthentication no' \
        'KbdInteractiveAuthentication no' \
        'UsePAM no' \
        'PermitUserEnvironment yes' \
        'ClientAliveInterval 30' \
        'ClientAliveCountMax 6' \
        'PrintMotd no' \
        > /etc/ssh/sshd_config.d/99-runpod.conf \
    && rm -f /etc/ssh/ssh_host_*

COPY start.sh /start.sh
RUN sed -i 's/\r$//' /start.sh && chmod 755 /start.sh

# 5. Build-time verification (zero missing shared libs, all CLI tools + sshd config valid)
RUN blender --version \
    && ! ldd /opt/blender/blender | grep -q "not found" \
    && ffmpeg -version | head -n 1 \
    && rsync --version | head -n 1 \
    && runpodctl --version \
    && ssh-keygen -q -t ed25519 -N "" -f /tmp/test_host_key \
    && sshd -t -h /tmp/test_host_key \
    && rm -f /tmp/test_host_key /tmp/test_host_key.pub

EXPOSE 22
WORKDIR /workspace
CMD ["/start.sh"]
