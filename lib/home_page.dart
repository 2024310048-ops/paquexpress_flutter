import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'delivery_page.dart';

class HomePage extends StatefulWidget {
  final String token;
  final int agentId;

  const HomePage({
    super.key,
    required this.token,
    required this.agentId,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> packages = [];
  bool loading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadPackages();
  }

  Future<void> loadPackages() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final res = await ApiService.getPackages(widget.agentId, widget.token);

      if (!mounted) return;

      if (res == null) {
        setState(() {
          packages = [];
          loading = false;
          errorMessage = 'No se pudo conectar con el servidor';
        });
        return;
      }

      setState(() {
        packages = List<Map<String, dynamic>>.from(res);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        packages = [];
        loading = false;
        errorMessage = 'Error: $e';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cargando paquetes: $e'),
          backgroundColor: Colors.red,
          action: SnackBarAction(
            label: 'Reintentar',
            textColor: Colors.white,
            onPressed: loadPackages,
          ),
        ),
      );
    }
  }

  void navigateToDelivery(Map<String, dynamic> package) async {
    // Navega a la página de entrega (NOMBRE CORRECTO: DeliveryPage)
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DeliveryPage(
          package: package,
          token: widget.token,
        ),
      ),
    );

    // Si la entrega fue exitosa, recarga la lista
    if (result == true) {
      loadPackages();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entregas asignadas'),
        backgroundColor: Colors.pink,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadPackages,
            tooltip: 'Recargar',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: loadPackages,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              : packages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.inbox_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No hay paquetes asignados',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: loadPackages,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Actualizar'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.pink,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadPackages,
                      child: ListView.builder(
                        itemCount: packages.length,
                        itemBuilder: (context, i) {
                          final p = packages[i];

                          // Extrae información del paquete
                          final packageId = (p['package_id'] ?? 
                                            p['id'] ?? 
                                            'Paquete ${i + 1}').toString();
                          
                          final destination = (p['destination'] ??
                                              p['address'] ??
                                              p['destino'] ??
                                              'Sin dirección').toString();
                          
                          final status = (p['status'] ?? 
                                         p['estado'] ?? 
                                         'pendiente').toString();

                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: status.toLowerCase() == 'entregado' 
                                    ? Colors.green 
                                    : Colors.orange,
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(
                                packageId,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(destination),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: status.toLowerCase() == 'entregado'
                                          ? Colors.green.withOpacity(0.2)
                                          : Colors.orange.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      status.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: status.toLowerCase() == 'entregado'
                                            ? Colors.green
                                            : Colors.orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => navigateToDelivery(p),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}