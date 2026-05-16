FROM lscr.io/linuxserver/webtop:ubuntu-kde

# Avoid interactive prompts during package installs
ENV DEBIAN_FRONTEND=noninteractive

# Install base dependencies + SSH server + curl + git
RUN apt-get update && apt-get install -y \
    openssh-server \
    curl \
    git \
    sudo \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 22 from NodeSource (includes npm, avoids conflicts)
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Install devcontainer CLI globally
RUN npm install -g @devcontainers/cli

# Configure SSH
RUN mkdir -p /var/run/sshd \
    && sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config \
    && sed -i 's/PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config \
    && ssh-keygen -A

# Grant abc user passwordless sudo
RUN echo 'abc ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers

# Set default password for abc user (change this!)
RUN echo 'abc:changeme' | chpasswd

# Expose VNC web UI and SSH ports
EXPOSE 3000 22

# Start SSH alongside the default webtop entrypoint
# LinuxServer images use s6-overlay; we add sshd as a service
RUN mkdir -p /etc/s6-overlay/s6-rc.d/sshd/dependencies.d \
    && echo "#!/command/execlineb -P\n/usr/sbin/sshd -D" \
       > /etc/s6-overlay/s6-rc.d/sshd/run \
    && chmod +x /etc/s6-overlay/s6-rc.d/sshd/run \
    && echo "longrun" > /etc/s6-overlay/s6-rc.d/sshd/type \
    && touch /etc/s6-overlay/s6-rc.d/user/contents.d/sshd
