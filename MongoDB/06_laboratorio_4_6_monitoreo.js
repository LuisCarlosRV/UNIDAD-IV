// LABORATORIO 4.6 – Monitoreo MongoDB 7
db.version();
db.serverStatus().connections;
db.serverStatus().opcounters;
db.serverStatus().mem;
db.serverStatus().wiredTiger.cache;
db.stats();
db.ventas.stats();
db.currentOp({ active: true });

// Consulta controlada y estadísticas de ejecución.
db.ventas.find({ estado: "pagada" }).explain("executionStats");
