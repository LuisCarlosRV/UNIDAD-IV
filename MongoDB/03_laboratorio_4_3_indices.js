// LABORATORIO 4.3 – MongoDB 7
// Medir antes de crear índices.
db.ventas.find({ idcliente: 101 }).explain("executionStats");

db.ventas.find(
  { estado: "pagada", fecha_venta: { $gte: ISODate("2026-01-01T00:00:00Z") } }
).sort({ fecha_venta: -1 }).limit(100).explain("executionStats");

// Crear índice simple y compuesto.
db.ventas.createIndex({ idcliente: 1 }, { name: "idx_ventas_cliente" });
db.ventas.createIndex(
  { estado: 1, fecha_venta: -1 },
  { name: "idx_ventas_estado_fecha" }
);

// Repetir mediciones.
db.ventas.find({ idcliente: 101 }).explain("executionStats");

db.ventas.find(
  { estado: "pagada", fecha_venta: { $gte: ISODate("2026-01-01T00:00:00Z") } }
).sort({ fecha_venta: -1 }).limit(100).explain("executionStats");

// Revisar índices, tamaño y estadísticas de uso.
db.ventas.getIndexes();
db.ventas.aggregate([{ $indexStats: {} }]);
db.ventas.stats();

// Prueba de escritura controlada: insertar 100 documentos de prueba.
const prueba = [];
for (let i = 1; i <= 100; i++) {
  prueba.push({
    idcliente: 7000 + i,
    fecha_venta: ISODate("2026-12-01T10:00:00Z"),
    estado: "pagada",
    importe: 150,
    ciudad: "Culiacán",
    registro_prueba: true
  });
}
db.ventas.insertMany(prueba);

// Limpiar únicamente los documentos marcados como prueba.
db.ventas.deleteMany({ registro_prueba: true });
