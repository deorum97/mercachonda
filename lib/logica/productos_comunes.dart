/// Nombres habituales, para escribir bien lo dictado ("dos leches" → "Leche") y
/// separar productos dichos seguidos ("pan leche huevos").
///
/// Los productos que ya ha usado la persona tienen prioridad sobre estos.
const productosComunes = [
  // Fruta y verdura
  'Aguacates', 'Ajos', 'Albahaca', 'Alcachofas', 'Apio', 'Berenjenas',
  'Brócoli', 'Calabacines', 'Calabaza', 'Cebollas', 'Cerezas', 'Champiñones',
  'Ciruelas', 'Coliflor', 'Espárragos', 'Espinacas', 'Frambuesas', 'Fresas',
  'Judías verdes', 'Kiwis', 'Lechuga', 'Limones', 'Mandarinas', 'Mangos',
  'Manzanas', 'Melocotones', 'Melón', 'Naranjas', 'Patatas', 'Pepinos',
  'Peras', 'Perejil', 'Pimientos', 'Piña', 'Plátanos', 'Puerros', 'Sandía',
  'Setas', 'Tomates', 'Uvas', 'Zanahorias',
  // Carne, pescado y fiambre
  'Atún', 'Bacalao', 'Beicon', 'Carne picada', 'Chorizo', 'Chuletas',
  'Gambas', 'Hamburguesas', 'Jamón', 'Jamón serrano', 'Jamón york',
  'Mejillones', 'Merluza', 'Pavo', 'Pechuga de pollo', 'Pollo', 'Salchichas',
  'Salchichón', 'Salmón', 'Sardinas', 'Ternera',
  // Lácteos y huevos
  'Huevos', 'Leche', 'Mantequilla', 'Margarina', 'Nata', 'Queso',
  'Queso rallado', 'Yogures',
  // Despensa
  'Aceite', 'Aceite de girasol', 'Aceite de oliva', 'Aceitunas', 'Alubias',
  'Arroz', 'Azúcar', 'Bizcochos', 'Cacao', 'Café', 'Cereales', 'Chocolate',
  'Espaguetis', 'Fideos', 'Galletas', 'Garbanzos', 'Harina', 'Kétchup',
  'Lentejas', 'Levadura', 'Macarrones', 'Mayonesa', 'Mermelada', 'Miel',
  'Mostaza', 'Nueces', 'Pan', 'Pan de molde', 'Pan rallado', 'Pasta',
  'Patatas fritas', 'Pimienta', 'Pimentón', 'Sal', 'Tomate frito', 'Vinagre',
  // Congelados y bebidas
  'Agua', 'Cerveza', 'Coca-Cola', 'Guisantes', 'Helado', 'Hielo', 'Pizza',
  'Refrescos', 'Vino', 'Zumo',
  // Casa e higiene
  'Bolsas de basura', 'Champú', 'Compresas', 'Desodorante', 'Detergente',
  'Estropajos', 'Fregasuelos', 'Gel', 'Jabón', 'Lavavajillas', 'Lejía',
  'Pañales', 'Papel de aluminio', 'Papel de cocina', 'Papel higiénico',
  'Pasta de dientes', 'Servilletas', 'Suavizante', 'Toallitas',
];
