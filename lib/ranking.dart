import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// (los datos vienen de la base de datos)
class RankingPage extends StatelessWidget {
  // super.key pasa la clave al widget padre
  const RankingPage({super.key});
  @override
  Widget build(BuildContext context) {
    // Este objeto permite hacer consultas a la base de datos
    final supabase = Supabase.instance.client;

    // Obtiene la orientación actual del dispositivo
    final orientation = MediaQuery.of(context).orientation;
    // true = horizontal (landscape), false = vertical (portrait)
    final isLandscape = orientation == Orientation.landscape;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Top 10 Mejores Tiempos"),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder(
        //consulta a la base de datos
        future: supabase
            .from('ranking') // Selecciona la tabla 'ranking'
            .select() // Selecciona todas las columnas
            .order(
              'aciertos',
              ascending: false,
            ) // Ordena por 'aciertos' de mayor a menor
            .limit(10), // Limita los resultados a 10 registros
        // Builder - función que construye la interfaz según el estado del Future
        builder: (context, snapshot) {
          // Si la conexión aún está esperando (cargando datos)
          if (snapshot.connectionState == ConnectionState.waiting) {
            // Muestra un indicador de carga circular en el centro
            return const Center(child: CircularProgressIndicator());
          }

          // Si hubo un error al cargar los datos
          if (snapshot.hasError) {
            // Muestra el mensaje de error en el centro de la pantalla
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          // Convierte los datos recibidos a una lista dinámica
          final datos = snapshot.data as List<dynamic>;

          // Si no hay datos en la lista (ranking vacío)
          if (datos.isEmpty) {
            return const Center(
              child: Text("Aún no hay récords. ¡Sé el primero!"),
            );
          }

          // Si el dispositivo está en modo vertical
          if (!isLandscape) {
            // Construye una lista vertical
            return _buildPortraitList(datos);
          }
          // Si el dispositivo está en modo horizontal construye un grid de 2 columnas
          return _buildLandscapeGrid(datos);
        },
      ),
    );
  }

  // Método que construye una lista vertical
  Widget _buildPortraitList(List<dynamic> datos) {
    // Solo construye los elementos visibles en pantalla
    return ListView.builder(
      padding: const EdgeInsets.all(10),

      // Número de elementos en la lista
      itemCount: datos.length,

      // Función que construye cada elemento de la lista
      itemBuilder: (context, index) {
        // Obtiene el jugador en la posición 'index'
        final jugador = datos[index];

        // Regresa una tarjeta (card) con la información del jugador
        return _buildRankingCard(jugador, index);
      },
    );
  }

  // Método que construye un grid de 2 columnas
  Widget _buildLandscapeGrid(List<dynamic> datos) {
    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        // Número de columnas
        crossAxisCount: 2,
        // Espacio vertical entre elementos
        mainAxisSpacing: 10,
        // Espacio horizontal entre elementos
        crossAxisSpacing: 10,
        // Relación ancho/alto de cada elemento
        childAspectRatio: 4.5,
      ),

      // Número de elementos en el grid
      itemCount: datos.length,

      // Función que construye cada elemento del grid
      itemBuilder: (context, index) {
        // Obtiene el jugador en la posición 'index'
        final jugador = datos[index];

        // Regresa una tarjeta con la información del jugador
        return _buildRankingCard(jugador, index);
      },
    );
  }

  // Método que construye una tarjeta de ranking reutilizable
  // objeto con datos del jugador (nombre, nivel, aciertos)
  // int index: posición en el ranking
  Widget _buildRankingCard(dynamic jugador, int index) {
    // Variables para almacenar el color y el ícono de la medalla
    Color medalColor;
    IconData medalIcon;

    // switch: estructura de control que ejecuta código según el valor de 'index'
    switch (index) {
      // Caso 0: Primer lugar (medalla de oro)
      case 0:
        medalColor = const Color(0xFFFFD700); // Color dorado (oro)
        medalIcon = Icons.emoji_events; // Ícono de trofeo
        break;
      // Caso 1: Segundo lugar (medalla de plata)
      case 1:
        medalColor = const Color(0xFFC0C0C0); // Color plateado (plata)
        medalIcon = Icons.emoji_events; // Ícono de trofeo
        break;

      // Caso 2: Tercer lugar (medalla de bronce)
      case 2:
        medalColor = const Color(0xFFCD7F32); // Color bronce
        medalIcon = Icons.emoji_events; // Ícono de trofeo
        break;

      // default: Para cualquier otra posición (4to lugar en adelante)
      default:
        medalColor = Colors.grey; // Color gris
        medalIcon = Icons.star_border; // Ícono de estrella vacía
    }

    return Card(
      //altura de la sombra
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),

      // shape: forma de la tarjeta con bordes redondeados
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),

      // child: contenido de la tarjeta
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: medalColor.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Center(
            // Si el índice es menor que 3 (top 3), muestra ícono
            // Si no, muestra número de posición
            child: index < 3
                ? Icon(
                    medalIcon,
                    color: medalColor,
                    size: 28,
                  ) // Ícono de medalla
                : Text(
                    "${index + 1}", // Número de posición (index+1 porque index empieza en 0)
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: medalColor,
                    ),
                  ),
          ),
        ),

        //texto principal del ListTile (nombre del jugador)
        title: Text(
          jugador['nombre'],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          "Nivel: ${jugador['nivel']}",
          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),

          // child: texto que muestra los clics (aciertos)
          child: Text(
            "${jugador['aciertos']} clics", // Muestra el número de aciertos
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}
