:- module(proylcc_logic,
	[
		connect/4
	]).

:- use_module(library(lists)).
:- use_module(library(random)).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% CONECTAR JUGADA
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

connect(Grilla, CantColumnas, Camino, Efectos) :-
	movimiento_valido(Grilla, Camino, CantColumnas),
	( tiene_ciclo(Camino) -> HayCiclo = true ; HayCiclo = false ),
	indices_a_eliminar(Grilla, Camino, HayCiclo, EliminadasBase0),
	preparar_bombas_por_lazo(Grilla, CantColumnas, Camino, HayCiclo, EliminadasBase0, GrillaConBombas, EliminadasBase),
	celdas_inundadas(Grilla, CantColumnas, EliminadasBase, InundadasBase),
	reemplazar_celdas_eliminadas(GrillaConBombas, EliminadasBase, InundadasBase, GrillaTemporal),
	contar_colores_eliminados(Grilla, EliminadasBase, LogrosBaseColor),
	contar_agua_nueva(Grilla, InundadasBase, CantAguaBase),
	contar_dulces_eliminados(Grilla, EliminadasBase, CantDulcesBase),
	aplicar_gravedad_con_anclas(GrillaTemporal, CantColumnas, GrillaConCaida, CantAnclasBase),
	construir_logros(LogrosBaseColor, CantAguaBase, CantAnclasBase, CantDulcesBase, LogrosBase),
	bombas_que_cayeron(GrillaTemporal, GrillaConCaida, CantColumnas, BombasQueCayeron),
	expandir_explosiones(GrillaConCaida, CantColumnas, BombasQueCayeron, [], [], EliminadasExplosion),
	celdas_inundadas(GrillaConCaida, CantColumnas, EliminadasExplosion, InundadasExplosion),
	reemplazar_celdas_eliminadas(GrillaConCaida, EliminadasExplosion, InundadasExplosion, GrillaPostExplosion),
	aplicar_gravedad_con_anclas(GrillaPostExplosion, CantColumnas, GrillaFinal, CantAnclasPorCaidaExplosion),
    contar_colores_eliminados(GrillaConCaida, EliminadasExplosion, LogrosExplosionColor),
    contar_agua_nueva(GrillaConCaida, InundadasExplosion, CantAguaExplosion),
    contar_anclas_eliminadas(GrillaConCaida, EliminadasExplosion, CantAnclasPorExplosion),
    CantAnclasExplosion is CantAnclasPorCaidaExplosion + CantAnclasPorExplosion,
    CantDulcesExplosion = 0,
    construir_logros(LogrosExplosionColor, CantAguaExplosion, CantAnclasExplosion, CantDulcesExplosion, LogrosExplosion),
	construir_efectos(GrillaTemporal, LogrosBase, GrillaConCaida, GrillaPostExplosion, GrillaFinal, LogrosExplosion, EliminadasExplosion, Efectos).

construir_logros(LogrosColor, CantAguaNueva, CantAnclas, CantDulces, Logros) :-
	( CantAguaNueva > 0 ->
		append(LogrosColor, [[~, CantAguaNueva]], LogrosConAgua)
	;
		LogrosConAgua = LogrosColor
	),
	( CantAnclas > 0 ->
		append(LogrosConAgua, [[a, CantAnclas]], LogrosConAnclas)
	;
		LogrosConAnclas = LogrosConAgua
	),
	( CantDulces > 0 ->
		append(LogrosConAnclas, [[d, CantDulces]], Logros)
	;
		Logros = LogrosConAnclas
	).


construir_efectos(GrillaTemporal, LogrosBase, GrillaConCaida, _, _, _, [], Efectos) :-
	Efectos = [
		effect(GrillaTemporal, [achieved(LogrosBase)]),
		effect(GrillaConCaida, [gravity])
	].


construir_efectos(GrillaTemporal, LogrosBase, GrillaConCaida, GrillaPostExplosion, GrillaFinal, LogrosExplosion, EliminadasExplosion, Efectos) :-
	EliminadasExplosion \= [],
	Efectos = [
		effect(GrillaTemporal, [achieved(LogrosBase)]),
		effect(GrillaConCaida, [gravity]),
		effect(GrillaPostExplosion, [achieved(LogrosExplosion)]),
		effect(GrillaFinal, [gravity])
	].


preparar_bombas_por_lazo(Grilla, CantColumnas, Camino, true, EliminadasBase, GrillaConBombas, Eliminadas) :-
	camino_hasta_primer_cierre(Camino, CaminoCerrado),
	lazo_sin_dulces(Grilla, CaminoCerrado),
	celdas_internas(CaminoCerrado, CantColumnas, Internas),
	celdas_internas_convertibles(Grilla, Internas, InternasConvertibles),
	convertir_en_bombas(Grilla, InternasConvertibles, GrillaConBombas),
	subtract(EliminadasBase, InternasConvertibles, Eliminadas).

preparar_bombas_por_lazo(Grilla, _, Camino, true, Eliminadas, Grilla, Eliminadas) :-
	camino_hasta_primer_cierre(Camino, CaminoCerrado),
	\+ lazo_sin_dulces(Grilla, CaminoCerrado).

preparar_bombas_por_lazo(Grilla, _, _, false, Eliminadas, Grilla, Eliminadas).


lazo_sin_dulces(Grilla, CaminoCerrado) :-
	forall(
		member(Indice, CaminoCerrado),
		(
			celda(Grilla, Indice, Celda),
			\+ tiene_dulce(Celda)
		)
	).


celdas_internas_convertibles(Grilla, Internas, Convertibles) :-
	findall(Indice,
		(
			member(Indice, Internas),
			celda(Grilla, Indice, Celda),
			celda_convertible_en_bomba(Celda)
		),
		Convertibles0),
	sort(Convertibles0, Convertibles).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% UTILIDADES BASICAS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

indice_a_posicion(Indice, CantColumnas, Fila, Columna) :-
	Fila is Indice // CantColumnas,
	Columna is Indice mod CantColumnas.


celda(Grilla, Indice, Celda) :-
	nth0(Indice, Grilla, Celda).


tiene_agua(Celda) :-
	member(~, Celda).


es_bomba(Celda) :-
	member(b, Celda).


tiene_dulce(Celda) :-
	member(d, Celda).


color_en_celda(Celda, Color) :-
	member(Color, [r, c, g, p, y]),
	member(Color, Celda).


color(Grilla, Indice, Color) :-
	celda(Grilla, Indice, Celda),
	color_en_celda(Celda, Color).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% VALIDACION DEL CAMINO
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

mismo_color(Grilla, Camino) :-
	todos_jugables_para_camino(Grilla, Camino),
	colores_no_dulces_del_camino(Grilla, Camino, Colores),
	Colores \= [],
	sort(Colores, [_]).


todos_jugables_para_camino(_, []).
todos_jugables_para_camino(Grilla, [I|Resto]) :-
	celda(Grilla, I, Celda),
	celda_jugable_para_camino(Celda),
	todos_jugables_para_camino(Grilla, Resto).


celda_jugable_para_camino(Celda) :-
	tiene_dulce(Celda), !.
celda_jugable_para_camino(Celda) :-
	color_en_celda(Celda, _).


colores_no_dulces_del_camino(_, [], []).
colores_no_dulces_del_camino(Grilla, [I|Resto], Colores) :-
	celda(Grilla, I, Celda),
	colores_no_dulces_del_camino(Grilla, Resto, ColoresResto),
	(
		tiene_dulce(Celda) ->
			Colores = ColoresResto
	;
		color_en_celda(Celda, Color) ->
			Colores = [Color|ColoresResto]
	;
		Colores = ColoresResto
	).


adyacentes(I1, I2, CantColumnas) :-
	indice_a_posicion(I1, CantColumnas, F1, C1),
	indice_a_posicion(I2, CantColumnas, F2, C2),
	(
		(F1 =:= F2, abs(C1 - C2) =:= 1)
	;
		(C1 =:= C2, abs(F1 - F2) =:= 1)
	).


camino_adyacente([_], _).
camino_adyacente([A, B | Resto], CantColumnas) :-
	adyacentes(A, B, CantColumnas),
	camino_adyacente([B | Resto], CantColumnas).


movimiento_valido(Grilla, Camino, CantColumnas) :-
	length(Camino, Largo),
	Largo >= 2,
	mismo_color(Grilla, Camino),
	camino_adyacente(Camino, CantColumnas).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% CICLOS / LAZOS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

tiene_ciclo(Camino) :-
	member(X, Camino),
	select(X, Camino, Resto),
	member(X, Resto).


camino_hasta_primer_cierre(Camino, CaminoCerrado) :-
	camino_hasta_primer_cierre(Camino, [], CaminoCerrado).
camino_hasta_primer_cierre([], Acumulado, Acumulado).


camino_hasta_primer_cierre([Celda|Resto], Acumulado, CaminoCerrado) :-
	( member(Celda, Acumulado) ->
		drop_hasta(Celda, Acumulado, CicloSinCierre),
		append(CicloSinCierre, [Celda], CaminoCerrado)
	;
		append(Acumulado, [Celda], NuevoAcumulado),
		camino_hasta_primer_cierre(Resto, NuevoAcumulado, CaminoCerrado)
	).


drop_hasta(Celda, [Celda|Resto], [Celda|Resto]) :- !.
drop_hasta(Celda, [_|Resto], Resultado) :-
	drop_hasta(Celda, Resto, Resultado).

color_del_camino(Grilla, Camino, Color) :-
	member(I, Camino),
	color(Grilla, I, Color), !.


indices_a_eliminar(Grilla, Camino, true, Eliminadas) :-
	( color_del_camino(Grilla, Camino, Color) ->
		findall(I,
			(
				nth0(I, Grilla, Celda),
				color_en_celda(Celda, Color),
				\+ tiene_dulce(Celda)
			),
			EliminadasColor),
		findall(Dulce,
			(
				member(Dulce, Camino),
				celda(Grilla, Dulce, CeldaDulce),
				tiene_dulce(CeldaDulce)
			),
			DulcesDelCamino),
		append(EliminadasColor, DulcesDelCamino, Eliminadas0),
		sort(Eliminadas0, Eliminadas)
	;
		sort(Camino, Eliminadas)
	).


indices_a_eliminar(_, Camino, false, Eliminadas) :-
	sort(Camino, Eliminadas).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% AGUA
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

adyacente_a_agua(Grilla, CantColumnas, Indice) :-
	nth0(OtroIndice, Grilla, Celda),
	tiene_agua(Celda),
	adyacentes(Indice, OtroIndice, CantColumnas).


semilla_agua(Grilla, _, Indice) :-
	nth0(Indice, Grilla, Celda),
	tiene_agua(Celda).


semilla_agua(Grilla, CantColumnas, Indice) :-
	adyacente_a_agua(Grilla, CantColumnas, Indice).


celdas_inundadas(Grilla, CantColumnas, Eliminadas, Inundadas) :-
	findall(Indice,
		(
			member(Indice, Eliminadas),
			semilla_agua(Grilla, CantColumnas, Indice)
		),
		Semillas0),
	sort(Semillas0, Semillas),
	cierre_inundacion(Semillas, Eliminadas, CantColumnas, [], Inundadas).


cierre_inundacion([], _, _, Visitadas, Inundadas) :-
	sort(Visitadas, Inundadas).


cierre_inundacion([X|Xs], Eliminadas, CantColumnas, Visitadas, Inundadas) :-
	member(X, Visitadas), !,
	cierre_inundacion(Xs, Eliminadas, CantColumnas, Visitadas, Inundadas).


cierre_inundacion([X|Xs], Eliminadas, CantColumnas, Visitadas, Inundadas) :-
	findall(Y,
		(
			member(Y, Eliminadas),
			adyacentes(X, Y, CantColumnas)
		),
		Vecinas),
	append(Xs, Vecinas, Cola),
	cierre_inundacion(Cola, Eliminadas, CantColumnas, [X|Visitadas], Inundadas).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% REEMPLAZAR CELDAS ELIMINADAS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

reemplazar_celdas_eliminadas(Grilla, Eliminadas, Inundadas, NuevaGrilla) :-
	reemplazar_celdas_eliminadas(Grilla, Eliminadas, Inundadas, 0, NuevaGrilla).


reemplazar_celdas_eliminadas([], _, _, _, []).
reemplazar_celdas_eliminadas([Celda|Resto], Eliminadas, Inundadas, Indice, [NuevaCelda|NuevaGrilla]) :-
	( member(Indice, Eliminadas) ->
		( member(Indice, Inundadas) ->
			NuevaCelda = [~]
		;
			NuevaCelda = []
		)
	;
		NuevaCelda = Celda
	),
	SiguienteIndice is Indice + 1,
	reemplazar_celdas_eliminadas(Resto, Eliminadas, Inundadas, SiguienteIndice, NuevaGrilla).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% LOGROS / OBJETIVOS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

contar_colores_eliminados(Grilla, Eliminadas, Cantidades) :-
	findall(Color,
		(
			member(I, Eliminadas),
			celda(Grilla, I, Celda),
			\+ tiene_dulce(Celda),
			color_en_celda(Celda, Color)
		),
		Colores),
	sort(Colores, ColoresUnicos),
	findall([Color, N],
		(
			member(Color, ColoresUnicos),
			include(=(Color), Colores, Ocurrencias),
			length(Ocurrencias, N)
		),
		Cantidades).

contar_dulces_eliminados(Grilla, Eliminadas, Cantidad) :-
	findall(I,
		(
			member(I, Eliminadas),
			celda(Grilla, I, Celda),
			tiene_dulce(Celda)
		),
		Dulces0),
	sort(Dulces0, Dulces),
	length(Dulces, Cantidad).
	

	contar_anclas_eliminadas(Grilla, Eliminadas, Cantidad) :-
	findall(I,
		(
			member(I, Eliminadas),
			celda(Grilla, I, Celda),
			member(a, Celda)
		),
		Anclas0),
	sort(Anclas0, Anclas),
	length(Anclas, Cantidad).


contar_agua_nueva(Grilla, Inundadas, Cantidad) :-
	findall(I,
		(
			member(I, Inundadas),
			nth0(I, Grilla, Celda),
			\+ tiene_agua(Celda)
		),
		AguasNuevas),
	length(AguasNuevas, Cantidad).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% GRAVEDAD
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

construir_columnas(Grilla, CantColumnas, Columnas) :-
	length(Grilla, Largo),
	CantFilas is Largo // CantColumnas,
	MaxColumna is CantColumnas - 1,
	MaxFila is CantFilas - 1,
	findall(Columna,
		(
			between(0, MaxColumna, C),
			findall(Celda,
				(
					between(0, MaxFila, F),
					Indice is F * CantColumnas + C,
					nth0(Indice, Grilla, Celda)
				),
				Columna)
		),
		Columnas).


aplicar_gravedad_columna(Columna, NuevaColumna) :-
	tipos_de_slots(Columna, Slots),
	piezas_de_columna(Columna, Piezas),
	llenar_slots(Slots, Piezas, NuevaColumna).
    aplicar_gravedad_todas([], []).


    aplicar_gravedad_todas([Columna|Resto], [NuevaColumna|Nuevas]) :-
	aplicar_gravedad_columna(Columna, NuevaColumna),
	aplicar_gravedad_todas(Resto, Nuevas).


reconstruir_grilla(Columnas, NuevaGrilla) :-
	transponer(Columnas, Filas),
	append(Filas, NuevaGrilla).
    transponer([], []).
    transponer([[]|_], []).
    transponer(Matriz, [Fila|Filas]) :-
	maplist(nth0(0), Matriz, Fila),
	maplist(quitar_cabeza, Matriz, RestoMatriz),
	transponer(RestoMatriz, Filas).

quitar_cabeza([_|T], T).

tipos_de_slots([], []).
tipos_de_slots([Celda|Resto], [Slot|Slots]) :-
	tipo_slot(Celda, Slot),
	tipos_de_slots(Resto, Slots).

tipo_slot(Celda, bloqueado) :-
	Celda = [-].
tipo_slot(Celda, agua) :-
	member(~, Celda), !.
tipo_slot(_, normal).


piezas_de_columna([], []).
piezas_de_columna([Celda|Resto], Piezas) :-
	( pieza_en_celda(Celda, Pieza) ->
		Piezas = [Pieza|RestoPiezas]
	;
		Piezas = RestoPiezas
	),
	piezas_de_columna(Resto, RestoPiezas).

pieza_en_celda(Celda, Pieza) :-
	quitar_contenido(~, Celda, SinAgua),
	SinAgua \= [],
	SinAgua \= [-],
	Pieza = SinAgua.


llenar_slots(Slots, Piezas, NuevaColumna) :-
	reverse(Slots, SlotsInvertidos),
	reverse(Piezas, PiezasInvertidas),
	llenar_desde_abajo(SlotsInvertidos, PiezasInvertidas, NuevaInvertida),
	reverse(NuevaInvertida, NuevaColumna).

llenar_desde_abajo([], [], []).
llenar_desde_abajo([bloqueado|RestoSlots], Piezas, [[-]|RestoColumna]) :-
	llenar_desde_abajo(RestoSlots, Piezas, RestoColumna).
llenar_desde_abajo([Slot|RestoSlots], [Pieza|RestoPiezas], [Celda|RestoColumna]) :-
	Slot \= bloqueado,
	construir_celda(Slot, Pieza, Celda),
	llenar_desde_abajo(RestoSlots, RestoPiezas, RestoColumna).
llenar_desde_abajo([Slot|RestoSlots], [], [Celda|RestoColumna]) :-
	Slot \= bloqueado,
	pieza_aleatoria(Pieza),
	construir_celda(Slot, Pieza, Celda),
	llenar_desde_abajo(RestoSlots, [], RestoColumna).

construir_celda(agua, Pieza, Celda) :-
	append(Pieza, [~], Celda).
construir_celda(normal, Pieza, Pieza).


pieza_aleatoria([d]) :-
	random_between(1, 100, 1), !.
pieza_aleatoria([Pieza]) :-
	random_member(Pieza,[r,c,g,p,y]).


aplicar_gravedad(Grilla, CantColumnas, NuevaGrilla) :-
	construir_columnas(Grilla, CantColumnas, Columnas),
	aplicar_gravedad_todas(Columnas, NuevasColumnas),
	reconstruir_grilla(NuevasColumnas, NuevaGrilla).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% GRAVEDAD CON ANCLAS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

aplicar_gravedad_con_anclas(Grilla, CantColumnas, NuevaGrilla) :-
	aplicar_gravedad_con_anclas(Grilla, CantColumnas, NuevaGrilla, _).

aplicar_gravedad_con_anclas(Grilla, CantColumnas, NuevaGrilla, CantAnclasTotal) :-
	aplicar_gravedad(Grilla, CantColumnas, GrillaConCaida),
	quitar_anclas_en_salida(GrillaConCaida, CantColumnas, GrillaSinAnclas, CantAnclas),

	( CantAnclas > 0 ->
		aplicar_gravedad_con_anclas(GrillaSinAnclas, CantColumnas, GrillaFinal, CantAnclasResto),
		CantAnclasTotal is CantAnclas + CantAnclasResto,
		NuevaGrilla = GrillaFinal
	;
		CantAnclasTotal = 0,
		NuevaGrilla = GrillaConCaida
	).

quitar_anclas_en_salida(Grilla, CantColumnas, NuevaGrilla, CantAnclas) :-
	quitar_anclas_en_salida(Grilla, Grilla, CantColumnas, 0, NuevaGrilla, CantAnclas).

quitar_anclas_en_salida([], _, _, _, [], 0).

quitar_anclas_en_salida([Celda|Resto], GrillaCompleta, CantColumnas, Indice, [NuevaCelda|NuevaGrilla], CantAnclas) :-
	( member(a, Celda),
	  ancla_en_fondo_jugable(GrillaCompleta, CantColumnas, Indice) ->
		quitar_contenido(a, Celda, CeldaSinAncla),
		normalizar_celda_sin_ancla(CeldaSinAncla, NuevaCelda),
		AnclaActual = 1
	;
		NuevaCelda = Celda,
		AnclaActual = 0
	),
	SiguienteIndice is Indice + 1,
	quitar_anclas_en_salida(Resto, GrillaCompleta, CantColumnas, SiguienteIndice, NuevaGrilla, CantAnclasResto),
	CantAnclas is AnclaActual + CantAnclasResto.

normalizar_celda_sin_ancla([], []).
normalizar_celda_sin_ancla([~], [~]).
normalizar_celda_sin_ancla(Celda, Celda).


ancla_en_fondo_jugable(Grilla, CantColumnas, Indice) :-
	length(Grilla, Largo),
	CantFilas is Largo // CantColumnas,
	MaxFila is CantFilas - 1,
	indice_a_posicion(Indice, CantColumnas, Fila, Columna),
	\+ (
		FilaAbajo is Fila + 1,
		between(FilaAbajo, MaxFila, OtraFila),
		OtroIndice is OtraFila * CantColumnas + Columna,
		nth0(OtroIndice, Grilla, OtraCelda),
		OtraCelda \= [-]
	).

    quitar_contenido(_, [], []).
    quitar_contenido(Contenido, [Contenido|Resto], NuevaCelda) :- !,
	quitar_contenido(Contenido, Resto, NuevaCelda).
    quitar_contenido(Contenido, [Otro|Resto], [Otro|NuevaCelda]) :-
	quitar_contenido(Contenido, Resto, NuevaCelda).
 

bombas_que_cayeron(GrillaAntes, GrillaDespues, CantColumnas, BombasQueCayeron) :-
	construir_columnas(GrillaAntes, CantColumnas, ColumnasAntes),
	construir_columnas(GrillaDespues, CantColumnas, ColumnasDespues),
	bombas_que_cayeron_columnas(ColumnasAntes, ColumnasDespues, CantColumnas, 0, Bombas0),
	sort(Bombas0, BombasQueCayeron).
    bombas_que_cayeron_columnas([], [], _, _, []).

bombas_que_cayeron_columnas([Antes|RestoAntes], [Despues|RestoDespues], CantColumnas, Columna, Bombas) :-
	bombas_que_cayeron_columna(Antes, Despues, CantColumnas, Columna, BombasColumna),
	SiguienteColumna is Columna + 1,
	bombas_que_cayeron_columnas(RestoAntes, RestoDespues, CantColumnas, SiguienteColumna, BombasResto),
	append(BombasColumna, BombasResto, Bombas).

bombas_que_cayeron_columna(ColumnaAntes, ColumnaDespues, CantColumnas, Columna, BombasCaidas) :-
	findall(FilaAntes,
		(
			nth0(FilaAntes, ColumnaAntes, CeldaAntes),
			es_bomba(CeldaAntes)
		),
		FilasAntes),
	findall(FilaDespues,
		(
			nth0(FilaDespues, ColumnaDespues, CeldaDespues),
			es_bomba(CeldaDespues)
		),
		FilasDespues),
	bombas_caidas_desde_filas(FilasAntes, FilasDespues, CantColumnas, Columna, BombasCaidas).

bombas_caidas_desde_filas([], [], _, _, []).
bombas_caidas_desde_filas([FilaAntes|RestoAntes], [FilaDespues|RestoDespues], CantColumnas, Columna, BombasCaidas) :-
	bombas_caidas_desde_filas(RestoAntes, RestoDespues, CantColumnas, Columna, BombasResto),
	( FilaDespues > FilaAntes ->
		Indice is FilaDespues * CantColumnas + Columna,
		BombasCaidas = [Indice|BombasResto]
	;
		BombasCaidas = BombasResto
	).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% BOMBAS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

bomba_activada(Grilla, CantColumnas, Eliminadas, Indice) :-
	celda(Grilla, Indice, Celda),
	es_bomba(Celda),
	(
		member(Indice, Eliminadas)
	;
		(
			member(Eliminada, Eliminadas),
			adyacentes(Indice, Eliminada, CantColumnas)
		)
	).

bombas_activadas(Grilla, CantColumnas, Eliminadas, Bombas) :-
	findall(Indice,
		bomba_activada(Grilla, CantColumnas, Eliminadas, Indice),
		Bombas0),
	sort(Bombas0, Bombas).


celda_eliminable(Celda) :-
	Celda \= [-],
	\+ tiene_dulce(Celda).

area_explosion(Grilla, Centro, CantColumnas, Afectadas) :-
	length(Grilla, Largo),
	CantFilas is Largo // CantColumnas,
	indice_a_posicion(Centro, CantColumnas, FilaCentro, ColumnaCentro),
	findall(Indice,
		(
			between(-1, 1, DeltaFila),
			between(-1, 1, DeltaColumna),
			Fila is FilaCentro + DeltaFila,
			Columna is ColumnaCentro + DeltaColumna,
			Fila >= 0,
			Fila < CantFilas,
			Columna >= 0,
			Columna < CantColumnas,
			Indice is Fila * CantColumnas + Columna,
			celda(Grilla, Indice, Celda),
			celda_eliminable(Celda)
		),
		Afectadas0),
	sort(Afectadas0, Afectadas). % elimina duplicados y ordena indices

expandir_explosiones(_, _, [], BombasExplotadas, Eliminadas, EliminadasFinal) :-
	sort(BombasExplotadas, _),
	sort(Eliminadas, EliminadasFinal).

expandir_explosiones(Grilla, CantColumnas, [Bomba|Resto], BombasExplotadas, Eliminadas, EliminadasFinal) :-
	member(Bomba, BombasExplotadas), !,
	expandir_explosiones(Grilla, CantColumnas, Resto, BombasExplotadas, Eliminadas, EliminadasFinal).

expandir_explosiones(Grilla, CantColumnas, [Bomba|Resto], BombasExplotadas, Eliminadas, EliminadasFinal) :-
	area_explosion(Grilla, Bomba, CantColumnas, Afectadas),
	append(Eliminadas, Afectadas, EliminadasConExplosion),
	findall(OtraBomba,
		(
			member(OtraBomba, Afectadas),
			OtraBomba \= Bomba,
			celda(Grilla, OtraBomba, Celda),
			es_bomba(Celda)
		),
		BombasEncadenadas),
	append(Resto, BombasEncadenadas, Cola),
	expandir_explosiones(Grilla, CantColumnas, Cola, [Bomba|BombasExplotadas], EliminadasConExplosion, EliminadasFinal).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% FUNCIONES DE BOMBAS POR INTERIOR DE LAZO
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

celdas_internas(Camino, CantColumnas, Internas) :-
	findall(F, (member(I, Camino), indice_a_posicion(I, CantColumnas, F, _)), Fs),
	findall(C, (member(I, Camino), indice_a_posicion(I, CantColumnas, _, C)), Cs),
	min_list(Fs, MinF0),
	max_list(Fs, MaxF0),
	min_list(Cs, MinC0),
	max_list(Cs, MaxC0),
	% Expandir bounding box por 1 para garantizar espacio exterior al lazo
	MinF is max(0, MinF0 - 1),
	MaxF is MaxF0 + 1,
	MinC is max(0, MinC0 - 1),
	MaxC is MaxC0 + 1,
	% Todos los indices del bounding box expandido
	findall(Index,
		(
			between(MinF, MaxF, F),
			between(MinC, MaxC, C),
			Index is F * CantColumnas + C
		),
		TodosBB0),
	sort(TodosBB0, TodosBB),
	% Semillas: celdas en el borde del BB expandido que no son parte del camino
	findall(Index,
		(
			member(Index, TodosBB),
			indice_a_posicion(Index, CantColumnas, F, C),
			(F =:= MinF ; F =:= MaxF ; C =:= MinC ; C =:= MaxC),
			\+ member(Index, Camino)
		),
		Semillas0),
	sort(Semillas0, Semillas),
	% Flood-fill exterior: se propaga por el BB sin cruzar el camino (pared)
	cierre_exterior(Semillas, TodosBB, Camino, CantColumnas, Exteriores),
	% Internas: dentro del BB original, no en camino y no alcanzadas desde afuera
	findall(Index,
		(
			between(MinF0, MaxF0, F),
			between(MinC0, MaxC0, C),
			Index is F * CantColumnas + C,
			\+ member(Index, Camino),
			\+ member(Index, Exteriores)
		),
		Internas0),
	sort(Internas0, Internas).


cierre_exterior(Semillas, TodosBB, Camino, CantColumnas, Exteriores) :-
	cierre_exterior(Semillas, TodosBB, Camino, CantColumnas, [], Exteriores0),
	sort(Exteriores0, Exteriores).

cierre_exterior([], _, _, _, Visitadas, Visitadas).
cierre_exterior([X|Xs], TodosBB, Camino, CantColumnas, Visitadas, Exteriores) :-
	member(X, Visitadas), !,
	cierre_exterior(Xs, TodosBB, Camino, CantColumnas, Visitadas, Exteriores).

cierre_exterior([X|Xs], TodosBB, Camino, CantColumnas, Visitadas, Exteriores) :-
	findall(Y,
		(
			member(Y, TodosBB),
			\+ member(Y, Camino),
			adyacentes(X, Y, CantColumnas)
		),
		Vecinas),
	append(Xs, Vecinas, Cola),
	cierre_exterior(Cola, TodosBB, Camino, CantColumnas, [X|Visitadas], Exteriores).

convertir_en_bombas(Grilla, Internas, NuevaGrilla) :-
	convertir_en_bombas(Grilla, Internas, 0, NuevaGrilla).

convertir_en_bombas([], _, _, []).
convertir_en_bombas([Celda|Resto], Internas, Index, [Nueva|RestoNuevo]) :-
	( member(Index, Internas),
	  celda_convertible_en_bomba(Celda) ->
		convertir_celda_en_bomba(Celda, Nueva)
	;
		Nueva = Celda
	),
	Siguiente is Index + 1,
	convertir_en_bombas(Resto, Internas, Siguiente, RestoNuevo).

celda_convertible_en_bomba(Celda) :-
	pieza_en_celda(Celda, Pieza),
	\+ member(b, Pieza).

convertir_celda_en_bomba(Celda, [b, ~]) :-
	tiene_agua(Celda), !.
convertir_celda_en_bomba(_, [b]).
