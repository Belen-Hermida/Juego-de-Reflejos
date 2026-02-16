import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'package:juego_basededatos/ranking.dart';

class Juego extends StatefulWidget {
  const Juego({super.key});

  @override
  State<Juego> createState() => _JuegoState();
}

class _JuegoState extends State<Juego> {
  // Configuración de juego
  // Lista que almacena las posiciones (índices) de los objetivos activos
  List<int> _posicionesObjetivos = [];
  // int? permite que la variable sea null o un número entero
  int? _errorIndex;
  int _aciertos = 0;
  int _nivelSeleccionado = 1;
  int _tiempoRestante = 60;
  // Timer? permite que sea null cuando no hay juego activo
  Timer? _timerJuego;
  // Indica si el juego está en progreso (true) o detenido (false)
  bool _jugando = false;

  // Cuenta regresiva inicial
  int _contadorRegresivo = 0;
  // Indica si se está mostrando la cuenta regresiva
  bool _mostrandoCuenta = false;
  //campo de texto donde el usuario ingresa su nombre
  final TextEditingController _nombreController = TextEditingController();

  // Inicia la cuenta de 3, 2, 1 antes de empezar
  void _iniciarCuentaRegresiva() {
    setState(() {
      _mostrandoCuenta = true;
      _contadorRegresivo = 3;
      _aciertos = 0;
      _tiempoRestante = 60;
      _errorIndex = null;
    });
    //crea un temporizador que se ejecuta repetidamente
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_contadorRegresivo > 1) {
        setState(() => _contadorRegresivo--);
      } else {
        timer.cancel();
        // Inicia la partida
        _empezarPartida();
      }
    });
  }

  // Activa el cronómetro y genera los objetivos iniciales
  void _empezarPartida() {
    setState(() {
      // Oculta la cuenta regresiva
      _mostrandoCuenta = false;
      // Marca que el juego está activo
      _jugando = true;
      _generarObjetivosIniciales();
    });
    // Crea un temporizador que se ejecuta cada segundo
    _timerJuego = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_tiempoRestante > 0) {
        setState(() => _tiempoRestante--);
      } else {
        _finalizarJuego();
      }
    });
  }

  // Genera la cantidad de objetivos según el nivel al empezar
  void _generarObjetivosIniciales() {
    setState(() {
      _posicionesObjetivos.clear();
      // Mientras la cantidad de objetivos sea menor al nivel seleccionado
      while (_posicionesObjetivos.length < _nivelSeleccionado) {
        // Genera un número aleatorio entre 0 y 39
        int nuevaPos = Random().nextInt(40);
        // Si la posición generada NO está ya en la lista (evita duplicados)
        if (!_posicionesObjetivos.contains(nuevaPos)) {
          // Agrega la nueva posición a la lista de objetivos
          _posicionesObjetivos.add(nuevaPos);
        }
      }
    });
  }

  // Solo mueve el botón que tocaste
  void _PresionarCuadro(int index) {
    // Si el juego NO está activo, no hace nada
    if (!_jugando) return;
    // Si la casilla tocada ES un objetivo
    if (_posicionesObjetivos.contains(index)) {
      setState(() {
        _aciertos++;

        // 1. Removemos solo el objetivo que el usuario tocó
        _posicionesObjetivos.remove(index);

        // 2. Buscamos una nueva posición libre para ese objetivo
        bool nuevoPuestoEncontrado = false;
        // Bucle que se repite hasta encontrar una posición libre
        while (!nuevoPuestoEncontrado) {
          // Genera una nueva posición aleatoria
          int nuevaPos = Random().nextInt(40);
          // Verificamos que no se encime con los otros objetivos activos
          if (!_posicionesObjetivos.contains(nuevaPos)) {
            // Agrega la nueva posición a la lista de objetivos
            _posicionesObjetivos.add(nuevaPos);
            nuevoPuestoEncontrado = true;
          }
        }
      });
    } else {
      setState(() {
        // Guarda el índice de la casilla incorrecta para mostrar efecto visual
        _errorIndex = index;
      });
      // Timer de un solo uso
      Timer(const Duration(milliseconds: 200), () {
        if (mounted) setState(() => _errorIndex = null);
      });
    }
  }

  void _finalizarJuego() {
    // Cancela el temporizador del juego
    _timerJuego?.cancel();
    // Marca que el juego ya no está activo
    setState(() => _jugando = false);
    // Muestra el diálogo para guardar el puntaje
    _mostrarDialogoGuardar();
  }

  // Guarda en la base de datos usando
  Future<void> _guardarResultado() async {
    // try-catch maneja posibles errores al guardar en la base de datos
    try {
      // Inserta un nuevo registro en la tabla 'ranking' de Supabase
      await Supabase.instance.client.from('ranking').insert({
        //guarda el texto ingresado por el usuario
        'nombre': _nombreController.text.isEmpty
            ? 'Anónimo'
            : _nombreController.text,
        'aciertos': _aciertos,
        'nivel': _nivelSeleccionado,
      });
      // Limpia el campo de texto
      _nombreController.clear();
      if (mounted) {
        // Cierra el diálogo actual
        Navigator.pop(context);
        // Navega a la pantalla de ranking
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const RankingPage()),
        );
      }
    } catch (e) {
      // Si ocurre un error, lo imprime en la consola
      debugPrint("Error al guardar en Supabase: $e");
    }
  }

  //Muestra un diálogo cuando termina el juego para guardar el puntaje
  void _mostrarDialogoGuardar() {
    showDialog(
      context: context,
      barrierDismissible:
          false, // barrierDismissible: false impide cerrar el diálogo tocando fuera de él
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("¡TIEMPO AGOTADO!", textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Muestra el número de aciertos en grande y azul
            Text(
              "Aciertos: $_aciertos",
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.blueAccent,
              ),
            ),
            // Muestra el nivel en el que jugó
            Text(
              "Nivel Seleccionado: $_nivelSeleccionado",
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            // Campo de texto para ingresar el nombre del jugador
            TextField(
              controller: _nombreController,
              decoration: const InputDecoration(
                hintText: "Escribe tu nombre",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: ElevatedButton(
              // Función que se ejecuta al presionar el botón
              onPressed: _guardarResultado,
              child: const Text("Guardar Puntaje"),
            ),
          ),
        ],
      ),
    );
  }

  // DESCRIPCIÓN: Construye la interfaz visual del juego
  // Este método se ejecuta cada vez que el estado cambia (setState)
  @override
  Widget build(BuildContext context) {
    // Detectar orientación
    final orientation = MediaQuery.of(context).orientation;
    // Determina si está en modo horizontal
    final isLandscape = orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text("Desafío de Reflejos"),
        centerTitle: true,
        actions: [
          // Botón de ícono para ir al ranking
          IconButton(
            icon: const Icon(Icons.emoji_events),
            // Función que se ejecuta al presionar el botón
            // Navega a la pantalla de ranking
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const RankingPage()),
            ),
          ),
        ],
      ),
      // Si está en horizontal, usa layout horizontal, si no, usa layout vertical
      body: isLandscape ? _buildLandscapeLayout() : _buildPortraitLayout(),
    );
  }

  // Layout para orientación vertical
  Widget _buildPortraitLayout() {
    return Column(
      children: [
        // Barra de tiempo visual
        LinearProgressIndicator(
          // Divide tiempo restante entre 60 para obtener el porcentaje
          value: _tiempoRestante / 60,
          backgroundColor: Colors.grey[300],
          color: _tiempoRestante < 5 ? Colors.red : Colors.orange,
          // Altura mínima de la barra
          minHeight: 8,
        ),

        Padding(
          padding: const EdgeInsets.all(15),
          // Row organiza widgets horizontalmente
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Tarjeta que muestra el tiempo restante
              _infoCard("TIEMPO", "$_tiempoRestante s"),
              // Tarjeta que muestra los puntos (aciertos)
              _infoCard("PUNTOS", "$_aciertos"),
            ],
          ),
        ),

        // Selector de niveles (Solo visible si no está jugando y mostrando cuenta regresiva)
        if (!_jugando && !_mostrandoCuenta) _selectorNivel(),

        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // El grid del juego (siempre visible)
              _gridJuego(),
              if (_mostrandoCuenta) _capaCuentaRegresiva(),
            ],
          ),
        ),
        // BOTÓN DE EMPEZAR
        if (!_jugando && !_mostrandoCuenta)
          Padding(
            padding: const EdgeInsets.only(bottom: 30),
            child: ElevatedButton(
              // Función que se ejecuta al presionar el botón
              onPressed: _iniciarCuentaRegresiva,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 50,
                  vertical: 20,
                ),
              ),
              child: const Text(
                "¡EMPEZAR!",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ),
      ],
    );
  }

  // Layout para orientación horizontal
  Widget _buildLandscapeLayout() {
    return Row(
      children: [
        // Panel lateral izquierdo con información
        Container(
          width: 180,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.5)),
          // SingleChildScrollView permite desplazamiento si el contenido es muy alto
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const SizedBox(height: 10),

                // Barra de tiempo compacta
                Container(
                  height: 120,
                  width: 12,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.grey[300],
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.bottomCenter,
                    heightFactor: _tiempoRestante / 60,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: _tiempoRestante < 5 ? Colors.red : Colors.orange,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // Info cards más compactos
                _infoCardCompact("TIEMPO", "$_tiempoRestante s"),
                const SizedBox(height: 8),
                _infoCardCompact("PUNTOS", "$_aciertos"),

                const SizedBox(height: 15),

                // Selector de niveles (Solo visible si no está jugando)
                if (!_jugando && !_mostrandoCuenta)
                  Column(
                    children: [
                      const Text(
                        "Nivel",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _selectorNivelVertical(),
                    ],
                  ),

                const SizedBox(height: 15),
                // BOTÓN DE EMPEZAR
                if (!_jugando && !_mostrandoCuenta)
                  ElevatedButton(
                    onPressed: _iniciarCuentaRegresiva,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    child: const Text(
                      "¡EMPEZAR!",
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),

        // Grid del juego
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              _gridJuego(),
              if (_mostrandoCuenta) _capaCuentaRegresiva(),
            ],
          ),
        ),
      ],
    );
  }

  // Crea una tarjeta de información (usada en modo vertical)
  Widget _infoCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          // Texto de la etiqueta (TIEMPO, PUNTOS)
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // Info card compacto para modo horizontal
  Widget _infoCardCompact(String label, String value) {
    return Container(
      // double.infinity: ocupa todo el ancho disponible
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Etiqueta más pequeña
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  //Selector de niveles horizontal (modo vertical de pantalla)
  Widget _selectorNivel() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      // Genera 5 elementos
      children: List.generate(5, (index) {
        // Convierte el índice en número de nivel (1, 2, 3, 4, 5)
        // index + 1 porque index empieza en 0
        int n = index + 1;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          // ChoiceChip: chip que se puede seleccionar
          child: ChoiceChip(
            visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            padding: EdgeInsets.zero,
            // label: texto que muestra el chip
            label: Text("Nivel $n"),
            // selected: indica si este chip está seleccionado
            selected: _nivelSeleccionado == n,
            // onSelected: función que se ejecuta cuando se toca el chip
            // val es true si se selecciona, false si se deselecciona
            onSelected: (val) => setState(() => _nivelSeleccionado = n),
          ),
        );
      }),
    );
  }

  // Selector de nivel vertical para modo horizontal
  Widget _selectorNivelVertical() {
    return Column(
      children: List.generate(5, (index) {
        int n = index + 1;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: SizedBox(
            width: double.infinity,
            child: ChoiceChip(
              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
              labelPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 0,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              label: Text("N $n", style: const TextStyle(fontSize: 11)),
              selected: _nivelSeleccionado == n,
              onSelected: (val) => setState(() => _nivelSeleccionado = n),
            ),
          ),
        );
      }),
    );
  }

  Widget _gridJuego() {
    // Detecta la orientación del dispositivo
    final orientation = MediaQuery.of(context).orientation;
    final isLandscape = orientation == Orientation.landscape;

    return GridView.builder(
      // padding: espacio alrededor del grid
      // Si está en horizontal: 10 píxeles, si no: 20 píxeles
      padding: EdgeInsets.all(isLandscape ? 10 : 20),
      // gridDelegate: define cómo se organiza el grid
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: isLandscape ? 4 : 10,
        crossAxisSpacing: isLandscape ? 4 : 10,
        childAspectRatio: isLandscape
            ? 1.3
            : 1.0, // Hace los botones más rectangulares y compactos en horizontal
      ),
      itemCount: 40,
      // itemBuilder: función que construye cada casilla
      itemBuilder: (context, index) {
        // Verifica si esta casilla es un objetivo activo
        bool esObjetivo = _posicionesObjetivos.contains(index) && _jugando;
        // Verifica si esta casilla tiene un error
        bool esError = _errorIndex == index;
        // GestureDetector: widget que detecta gestos
        return GestureDetector(
          // onTapDown: se ejecuta cuando el usuario presiona la casilla
          onTapDown: (_) => _PresionarCuadro(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              // color: color de fondo de la casilla
              color: esError
                  ? Colors.redAccent
                  : (esObjetivo ? null : Colors.white),
              // Si es objetivo → gradiente de cyan a azul
              gradient: esObjetivo
                  ? const LinearGradient(colors: [Colors.cyan, Colors.blue])
                  : null,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5),
              ],
            ),
            child: esObjetivo
                ? Icon(
                    // Si es objetivo → muestra ícono de rayo
                    Icons.bolt,
                    color: Colors.white,
                    size: isLandscape ? 20 : 24,
                  )
                : (esError
                      // Si hay error → muestra ícono de X
                      ? Icon(
                          Icons.close,
                          color: Colors.white,
                          size: isLandscape ? 20 : 24,
                        )
                      // Si no es objetivo ni error → no muestra nada
                      : null),
          ),
        );
      },
    );
  }

  Widget _capaCuentaRegresiva() {
    return Container(
      // color: blanco con 80% de opacidad
      color: Colors.white.withOpacity(0.8),
      child: Center(
        // Texto que muestra el número de la cuenta regresiva
        child: Text(
          "$_contadorRegresivo",
          style: const TextStyle(
            fontSize: 100,
            fontWeight: FontWeight.bold,
            color: Colors.blueAccent,
          ),
        ),
      ),
    );
  }
}
