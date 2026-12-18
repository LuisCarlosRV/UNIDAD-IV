// LABORATORIO 4.4 – Optimización NoSQL / MongoDB 7

// 1) Índice compuesto y consulta filtrada/ordenada.
db.ventas.createIndex(
  { estado: 1, fecha_venta: -1 },
  { name: "idx_ventas_estado_fecha" }
);

db.ventas.find({ estado: "pagada" })
  .sort({ fecha_venta: -1 })
  .limit(100)
  .explain("executionStats");

// 2) Pipeline: ventas agrupadas por cliente.
db.ventas.aggregate([
  { $match: { estado: "pagada" } },
  {
    $group: {
      _id: "$idcliente",
      totalVentas: { $sum: "$importe" },
      operaciones: { $sum: 1 }
    }
  },
  { $sort: { totalVentas: -1 } },
  { $limit: 10 }
]);

// 3) Ejemplo de documento referenciado.
db.ventas_modelo_referenciado.insertOne({
  idcliente: 101,
  fecha_venta: ISODate("2026-02-02T09:15:00Z"),
  estado: "pagada",
  importe: 1200,
  cliente_ref: ObjectId("650000000000000000000001")
});

// 4) Ejemplo desnormalizado: datos del cliente incrustados.
db.ventas_modelo_desnormalizado.insertOne({
  idcliente: 101,
  fecha_venta: ISODate("2026-02-02T09:15:00Z"),
  estado: "pagada",
  importe: 1200,
  cliente: {
    nombre: "Cliente de prueba",
    ciudad: "Culiacán"
  }
});

// Comparar documentos y tamaños de colecciones.
db.ventas_modelo_referenciado.find().pretty();
db.ventas_modelo_desnormalizado.find().pretty();
db.ventas_modelo_referenciado.stats();
db.ventas_modelo_desnormalizado.stats();

// Nota: son colecciones didácticas independientes; no modifican ventas.
