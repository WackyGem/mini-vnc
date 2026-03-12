FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    xfce4 xfce4-terminal dbus-x11 \
    tigervnc-standalone-server tigervnc-common tigervnc-tools xauth \
    novnc websockify \
    chromium \
    imagemagick \
    socat \
    fonts-dejavu \
    fonts-noto-cjk \
    fonts-wqy-zenhei \
    ca-certificates \
  && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash app
COPY start.sh /start.sh
RUN chmod +x /start.sh
COPY zeroomega-3.4.5 /opt/zeroomega-3.4.5
RUN chown -R app:app /opt/zeroomega-3.4.5

USER app
ENV HOME=/home/app
WORKDIR /home/app

EXPOSE 6080 9222
CMD ["/start.sh"]
