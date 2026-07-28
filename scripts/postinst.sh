#!/bin/bash
# ==============================================
# postinst - post-install hook
# Args: $1 = extract dir
# ==============================================

echo "[postinst] Enabling and starting bootanim service..."

systemctl daemon-reload
systemctl enable bootanim.service
systemctl start bootanim.service

echo "[postinst] bootanim service started."
