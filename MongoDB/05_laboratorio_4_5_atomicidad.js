// LABORATORIO 4.5 – Actualización atómica en MongoDB 7
// Documento de prueba separado para no alterar ventas originales.
db.concurrencia_prueba.updateOne(
  { _id: "contador" },
  { $setOnInsert: { valor: 0 } },
  { upsert: true }
);

// Ejecuta este incremento desde dos ventanas mongosh varias veces.
db.concurrencia_prueba.updateOne(
  { _id: "contador" },
  { $inc: { valor: 1 } }
);

db.concurrencia_prueba.findOne({ _id: "contador" });
