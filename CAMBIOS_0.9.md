# Terranti alfa 0.9 — Fronteras vivas

## IA estratégica local
- `scripts/clan_mind.gd`: estrategia mensual de cada clan vecino, con objetivos y motivos visibles. Considera reservas, población, fuerzas, personalidad del líder, agravios, opinión y treguas.
- Los clanes pueden declarar una guerra al jugador en condiciones de hostilidad, capacidad militar y suministros. El modo fácil no inicia guerras espontáneas.
- Movilización de guardianes existentes, con coste de alimentos, mantenimiento mensual, moral y retirada. Reclutamiento desde oficios civiles con un coste real y límites de población.
- Una oferta de paz permite terminar una guerra sin coste adicional. Firmar la paz establece una tregua de doce meses; romperla cuesta legitimidad. No equivale a una IA que conversa libremente.
- La diplomacia acepta regalos de comida reales, con seis meses de espera. Los intercambios se suspenden si comprometen las reservas del vecino y ya no entregan madera gratis.
- Los vecinos eligen obras según sus necesidades: campos, viviendas, leñadores, canteras, almacenes y torres.

## Juego e interfaz
- Vecinos: intención, motivo, población, fuerza desplegada, treguas y acciones según contexto.
- Avisos de guerreros enemigos en HUD y Ejército, anillos y marcadores sobre guardianes en campaña.
- Migración de guardados sin estrategia; comprobación del estado estratégico y limpieza de objetivos de campaña obsoletos al cargar.
- Los objetivos de tropas enemigas se ajustan al cambio de casa gobernante; se limitan las ganancias de habilidad militar.

## Alcance real
La diplomacia nueva se centra en las relaciones entre los vecinos y el asentamiento central. Todavía no hay guerras completas entre todos los pares de clanes ni un sistema de conquista enemiga del asentamiento central. No se introducen nuevos periodos históricos. La IA es de utilidades y reglas, no un LLM. Se evalúa una vez al mes, sin dependencias externas. No hay mediciones de FPS.

Se incorpora `tests/test_alpha09.gd` al verificador. No se ha podido ejecutar Godot en este entorno. Consulta VERIFICACION.md.
