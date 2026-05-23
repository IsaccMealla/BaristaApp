import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart'; // Importante: asegúrate de tener fl_chart en pubspec.yaml
import 'dart:async';
import 'dart:math';

class AppColors {
  static const background = Color(0xFF020617);
  static const cardBg = Color(0xFF1E293B);
  static const accent = Color(0xFF38BDF8);
  static const success = Color(0xFF4ADE80);
  static const warning = Color(0xFFFBBF24);
  static const textPrimary = Color(0xFFF8FAFC);
}

void main() => runApp(const BaristaApp());

class BaristaApp extends StatelessWidget {
  const BaristaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Barista Humanoide',
      theme: ThemeData(
        brightness: Brightness.dark,
        textTheme: GoogleFonts.urbanistTextTheme(Theme.of(context).textTheme),
      ),
      home: const DashboardScreen(),
    );
  }
}

// Convertimos la pantalla en StatefulWidget para manejar interacciones y datos en vivo
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Variables de Estado (Simulando la lectura de sensores)
  bool isPreparing = false;
  double currentWeight = 0.0;
  double currentTemp = 24.0;
  String robotStatus = "En Espera";
  
  // Datos para la gráfica
  List<FlSpot> weightDataPoints = [const FlSpot(0, 0)];
  Timer? _simulationTimer;
  double _timeX = 0;

  // Función que simula el vertido de café (Lazo Cerrado Falso)
  void _iniciarPreparacion() {
    if (isPreparing) return; // Evita dobles clics

    setState(() {
      isPreparing = true;
      robotStatus = "Vertiendo...";
      currentWeight = 0.0;
      currentTemp = 90.0; // Simulamos que el agua caliente entra
      weightDataPoints = [const FlSpot(0, 0)];
      _timeX = 0;
    });

    // Un Timer que se ejecuta cada 500 milisegundos simulando la llegada de datos MQTT
    _simulationTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      setState(() {
        _timeX += 0.5;
        // Simulamos que el peso sube con un poco de "ruido" de sensor
        currentWeight += 5.0 + (Random().nextDouble() * 2); 
        
        // Agregamos el nuevo punto a la gráfica
        weightDataPoints.add(FlSpot(_timeX, currentWeight));

        // Si llega a 50 gramos (un espresso doble), detenemos la simulación
        if (currentWeight >= 50.0) {
          currentWeight = 50.0; // Clavamos el peso final
          isPreparing = false;
          robotStatus = "Completado";
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // CABECERA
              const Text("BARISTA HUMANOIDE", style: TextStyle(color: AppColors.accent, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2)),
              const Text("Panel de Control", style: TextStyle(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              
              // GRID DE TARJETAS (BENTO) - Ahora los datos son variables
              Row(
                children: [
                  Expanded(child: _buildBentoCard("ESTADO", robotStatus, Icons.wifi, isPreparing ? AppColors.warning : AppColors.success)),
                  const SizedBox(width: 15),
                  Expanded(child: _buildBentoCard("PESO ACTUAL", "${currentWeight.toStringAsFixed(1)} g", Icons.balance, AppColors.accent)),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(child: _buildBentoCard("TEMP. AGUA", "${currentTemp.toStringAsFixed(1)}°C", Icons.thermostat, currentTemp > 60 ? Colors.orange : AppColors.success)),
                  const SizedBox(width: 15),
                  Expanded(child: _buildBentoCard("BRAZOS", isPreparing ? "En Movimiento" : "Listos", Icons.precision_manufacturing, AppColors.textPrimary)),
                ],
              ),
              const SizedBox(height: 20),

              // GRÁFICA DE TELEMETRÍA EN TIEMPO REAL
              Expanded(
                child: Container(
                  padding: const EdgeInsets.only(top: 20, left: 10, right: 20, bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: AppColors.accent.withOpacity(0.2), width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 10, bottom: 10),
                        child: Text("Telemetría PID (Peso / Tiempo)", style: TextStyle(color: AppColors.accent.withOpacity(0.8), fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      Expanded(
                        child: LineChart(
                          LineChartData(
                            minX: 0,
                            maxX: 10, // 10 segundos de simulación
                            minY: 0,
                            maxY: 60, // 60 gramos máximo en la gráfica
                            gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: Colors.white10, strokeWidth: 1)),
                            titlesData: FlTitlesData(
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22, interval: 2, getTitlesWidget: (value, meta) => Text('${value.toInt()}s', style: const TextStyle(color: Colors.white54, fontSize: 10)))),
                              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 35, interval: 20, getTitlesWidget: (value, meta) => Text('${value.toInt()}g', style: const TextStyle(color: Colors.white54, fontSize: 10)))),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: weightDataPoints,
                                isCurved: true,
                                color: AppColors.accent,
                                barWidth: 3,
                                isStrokeCapRound: true,
                                dotData: const FlDotData(show: false), // Ocultar los puntos para que parezca una línea de osciloscopio
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: AppColors.accent.withOpacity(0.15), // Gradiente debajo de la línea
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // BOTÓN DE ACCIÓN INTERACTIVO
              GestureDetector(
                onTap: _iniciarPreparacion,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: double.infinity,
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isPreparing 
                          ? [AppColors.warning, AppColors.warning.withOpacity(0.7)] 
                          : [AppColors.success, AppColors.success.withOpacity(0.6)]
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: (isPreparing ? AppColors.warning : AppColors.success).withOpacity(0.4),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      )
                    ]
                  ),
                  child: Center(
                    child: Text(
                      isPreparing ? "PREPARANDO CAFÉ..." : "INICIAR PREPARACIÓN", 
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1)
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget de tarjeta Bento (sin cambios visuales, pero recibe datos variables)
  Widget _buildBentoCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardBg.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: color.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.bold)),
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}