:- module(init, [ init/4 ]).

/**
 * init(-Grid, -NumOfColumns, -Goals, -Moves).
 * 
 * Predicado especificando la grilla inicial, que será mostrada al comienzo del juego, donde:
 * - Grid es una lista plana con las celdas que conforman la grilla
 * - NumOfColumns es la cantidad de columnas (determina las dimensiones)
 * - Goals es una lista con los objetivos del juego, por ejemplo, [[r, 10], [g, 7], [p, 15], [~, 21]] (recolectar 10 rojos, 7 verdes, etc).
 * - Moves es la cantidad de movimientos disponibles para el jugador.
 * 
 * Representación de contenido de una celda:
 * r = red
 * c = cyan
 * p = purple
 * y = yellow
 * g = green
 * - = obstáculo (celda no jugable)
 * ~ = agua
 * a = ancla
 * d = caramelo
 */

init([
	% Fila 0 (índices 0-7)
	[-], [r], [c], [y], [a], [-], [-], [-],
	% Fila 1 (índices 8-15)
	[r], [r], [r], [g], [r], [-], [-], [-],
	% Fila 2 (índices 16-23)
	[r], [d], [r], [r], [a], [g], [-], [-],
	% Fila 3 (índices 24-31)
	[r], [r], [r], [r], [d], [y], [g], [-],
	% Fila 4 (índices 32-39)
	[r, ~], [r, ~], [-], [y], [c, ~], [y, ~], [c, ~], [c],
	% Fila 5 (índices 40-47)
	[a, ~], [c, ~], [-], [g, ~], [c, ~], [y, ~], [c, ~], [-],
	% Fila 6 (índices 48-55)
	[c, ~], [d, ~], [g, ~], [g, ~], [c, ~], [c, ~], [-], [-],
	% Fila 7 (índices 56-63)
	[c, ~], [p, ~], [p, ~], [y, ~], [y, ~], [-], [-], [-],
	% Fila 8 (índices 64-71)
	[-], [p, ~], [p, ~], [c], [-], [-], [-], [-]
], 8, [[r, 10], [g, 10], [p, 15], [~, 21], [a, 3]], 35).
