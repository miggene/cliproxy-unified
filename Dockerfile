FROM eceasy/cli-proxy-api:latest

# Install Python 3 + pip + supervisor
RUN apk add --no-cache python3 py3-pip supervisor

# Install CPA-Dashboard dependencies
COPY CPA-Dashboard/requirements.txt /tmp/requirements.txt
RUN pip3 install --no-cache-dir --break-system-packages -r /tmp/requirements.txt

# Copy CPA-Dashboard application
COPY --chown=root:root CPA-Dashboard /CPA-Dashboard

# Create supervisord config directory
RUN mkdir -p /etc/supervisor/conf.d

# Create log directory
RUN mkdir -p /CLIProxyAPI/logs

# Copy supervisord config (will be added in next step)
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Default command: supervisord
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
