module.exports = {
  apps: [{
    name: 'fusion',
    script: 'npm',
    args: 'run preview',
    cwd: '/var/www/fusion',
    instances: 1,
    autorestart: true,
    watch: false,
    max_memory_restart: '1G',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    env_production: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    error_file: '/var/log/pm2/fusion-error.log',
    out_file: '/var/log/pm2/fusion-out.log',
    log_file: '/var/log/pm2/fusion-combined.log',
    time: true,
    log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
    merge_logs: true,
    max_restarts: 10,
    min_uptime: '10s',
    restart_delay: 4000,
    kill_timeout: 5000,
    listen_timeout: 3000,
    shutdown_with_message: true
  }]
};

