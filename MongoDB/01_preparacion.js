
// UNIDAD IV
// Preparacion de MongoDB 7
// Base de datos: BDventas

db.ventas.insertMany([
    {
        idcliente: 101,
        fecha_venta: ISODate("2026-01-10T10:00:00Z"),
        estado: "pagada",
        importe: 850,
        ciudad: "Culiacán"
    },
    {
        idcliente: 102,
        fecha_venta: ISODate("2026-01-11T12:30:00Z"),
        estado: "pendiente",
        importe: 320.50,
        ciudad: "Mazatlán"
    },
    {
        idcliente: 101,
        fecha_venta: ISODate("2026-02-02T09:15:00Z"),
        estado: "pagada",
        importe: 1200,
        ciudad: "Culiacán"
    }
]);

// Verificar registros
db.ventas.find().pretty();

// Verificar cantidad
db.ventas.countDocuments();
