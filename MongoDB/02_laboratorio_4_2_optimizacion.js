// LABORATORIO 4.2 – MongoDB 7
// Ejecutar: mongosh "mongodb://127.0.0.1:27017/BDventas" MongoDB/02_laboratorio_4_2_optimizacion.js

// 1) Insertar 10,000 ventas adicionales.
const docs = [];
for (let g = 1; g <= 10000; g++) {
  docs.push({
    idcliente: 100 + (g % 900),
    fecha_venta: new Date(Date.UTC(2026, 0, 1) + (g % 365) * 86400000),
    estado: g % 3 === 0 ? "pendiente" : "pagada",
    importe: Number((100 + (g % 50000) / 100).toFixed(2)),
    ciudad: g % 2 === 0 ? "Culiacán" : "Mazatlán"
  });
  if (docs.length === 1000) {
    db.ventas.insertMany(docs);
    docs.length = 0;
  }
}
if (docs.length) db.ventas.insertMany(docs);

// 2) Confirmar volumen.
print("Total de ventas:");
print(db.ventas.countDocuments());

// 3) Consulta de referencia y estadísticas.
db.ventas.find({
  fecha_venta: {
    $gte: ISODate("2026-01-10T00:00:00Z"),
    $lt: ISODate("2026-01-11T00:00:00Z")
  }
}).explain("executionStats");

// 4) Reescritura con proyección limitada.
db.ventas.find(
  {
    fecha_venta: {
      $gte: ISODate("2026-01-10T00:00:00Z"),
      $lt: ISODate("2026-01-11T00:00:00Z")
    }
  },
  { _id: 0, idcliente: 1, importe: 1 }
).explain("executionStats");

// 5) Estadísticas de la colección.
db.ventas.stats();
