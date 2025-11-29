// lib/delivery_page.dart
import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'package:geolocator/geolocator.dart';

class DeliveryPage extends StatefulWidget {
  final Map<String, dynamic> package;
  final String token;

  const DeliveryPage({
    super.key,
    required this.package,
    required this.token,
  });

  @override
  State<DeliveryPage> createState() => _DeliveryPageState();
}

class _DeliveryPageState extends State<DeliveryPage> {
  bool sending = false;

  Future<void> sendDelivery() async {
    setState(() {
      sending = true;
    });

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final fakePhotoBytes = List<int>.generate(100, (i) => i);

      bool? ok = await ApiService.sendDeliveryBytes(
        widget.package['id'] as int,
        fakePhotoBytes,
        'delivery_photo.jpg',
        position.latitude,
        position.longitude,
        widget.token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok == true ? 'Entrega enviada correctamente' : 'Error al enviar',
          ),
          backgroundColor: ok == true ? Colors.green : Colors.red,
        ),
      );

      if (ok == true) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Entrega #${widget.package['id']}'),
        backgroundColor: Colors.pink,
      ),
      body: sending
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.pink),
                  SizedBox(height: 16),
                  Text('Enviando entrega...'),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text('Paquete #${widget.package['id']}',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(widget.package['destination']?.toString() ?? 'Sin destino'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: sendDelivery,
                    icon: const Icon(Icons.send),
                    label: const Text('Enviar Entrega'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}