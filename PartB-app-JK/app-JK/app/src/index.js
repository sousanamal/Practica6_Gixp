const express = require('express');
const { Pool } = require('pg');
const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Configuració de la base de dades
const pool = new Pool({
  host: process.env.DB_HOST || 'postgres-db',
  port: process.env.DB_PORT || 5432,
  database: process.env.DB_NAME || 'appdb',
  user: process.env.DB_USER || 'appuser',
  password: process.env.DB_PASS || 'postgres123',
  max: 10,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 2000,
});

// Provar connexió a la base de dades
async function testDatabaseConnection() {
  try {
    const client = await pool.connect();
    const result = await client.query('SELECT version()');
    client.release();
    return {
      connected: true,
      version: result.rows[0].version,
    };
  } catch (error) {
    return {
      connected: false,
      error: error.message,
    };
  }
}

// Endpoints
app.get('/', (req, res) => {
  res.json({
    message: '🚀 Aplicació desplegada amb pipeline CD/CI local',
    version: process.env.APP_VERSION || '1.0.0',
    environment: process.env.NODE_ENV || 'development',
    timestamp: new Date().toISOString(),
    hostname: require('os').hostname(),
    registry: process.env.DOCKER_REGISTRY || 'localhost:5000',
  });
});

app.get('/health', async (req, res) => {
  const dbStatus = await testDatabaseConnection();
  
  res.status(200).json({
    status: 'healthy',
    checks: {
      database: dbStatus.connected ? 'connected' : 'disconnected',
      memory: process.memoryUsage(),
      uptime: process.uptime(),
    },
    version: process.env.APP_VERSION,
    timestamp: new Date().toISOString(),
  });
});

app.get('/api/status', (req, res) => {
  res.json({
    status: 'operational',
    services: {
      api: 'running',
      database: 'connected',
      cache: 'disabled',
    },
    metrics: {
      request_count: Math.floor(Math.random() * 1000),
      average_response_time: '45ms',
      error_rate: '0.1%',
    },
  });
});

app.get('/metrics', (req, res) => {
  const used = process.memoryUsage();
  
  const metrics = `
# HELP nodejs_version_info Node.js version info.
# TYPE nodejs_version_info gauge
nodejs_version_info{version="${process.version}"} 1

# HELP process_cpu_user_seconds_total Total user CPU time spent in seconds.
# TYPE process_cpu_user_seconds_total counter
process_cpu_user_seconds_total ${process.cpuUsage().user / 1000000}

# HELP process_memory_bytes Process memory usage in bytes.
# TYPE process_memory_bytes gauge
process_memory_bytes{rss="rss"} ${used.rss}
process_memory_bytes{heapTotal="heapTotal"} ${used.heapTotal}
process_memory_bytes{heapUsed="heapUsed"} ${used.heapUsed}
process_memory_bytes{external="external"} ${used.external}

# HELP http_requests_total Total HTTP requests.
# TYPE http_requests_total counter
http_requests_total{method="get",handler="/health"} ${Math.floor(Math.random() * 100)}
http_requests_total{method="get",handler="/api/status"} ${Math.floor(Math.random() * 50)}
  `;
  
  res.set('Content-Type', 'text/plain');
  res.send(metrics);
});

app.get('/api/health/db', async (req, res) => {
  try {
    const dbInfo = await testDatabaseConnection();
    
    if (dbInfo.connected) {
      res.json({
        status: 'connected',
        database: 'PostgreSQL',
        version: dbInfo.version.split(' ')[1],
        connection: 'stable',
      });
    } else {
      res.status(503).json({
        status: 'disconnected',
        error: dbInfo.error,
      });
    }
  } catch (error) {
    res.status(500).json({
      status: 'error',
      error: error.message,
    });
  }
});

// Endpoint per a Jenkins/CI
app.get('/ci/webhook', (req, res) => {
  res.json({
    ci: 'jenkins',
    status: 'ready',
    endpoints: ['/health', '/api/status', '/metrics'],
    registry: process.env.DOCKER_REGISTRY || 'localhost:5000',
  });
});

// Iniciar servidor
app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Aplicació executant-se al port ${PORT}`);
  console.log(`📦 Versió: ${process.env.APP_VERSION || '1.0.0'}`);
  console.log(`🌍 Entorn: ${process.env.NODE_ENV || 'development'}`);
  console.log(`🐳 Registry: ${process.env.DOCKER_REGISTRY || 'localhost:5000'}`);
  console.log(`🗄️  Base de dades: ${process.env.DB_HOST || 'postgres-db'}:${process.env.DB_PORT || 5432}`);
});
