import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/errors/app_failure.dart';
import '../../core/extensions/context_extensions.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../utils/validators.dart';
import '../../widgets/common/common_widgets.dart';

/// Formulario crear / editar propiedad (admin y agente).
class PropertyFormScreen extends ConsumerStatefulWidget {
  const PropertyFormScreen({super.key, this.propertyId});

  final String? propertyId;

  @override
  ConsumerState<PropertyFormScreen> createState() => _PropertyFormScreenState();
}

class _PropertyFormScreenState extends ConsumerState<PropertyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _city = TextEditingController();
  final _zone = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController(text: '-17.7833');
  final _lng = TextEditingController(text: '-63.1821');
  final _landArea = TextEditingController();
  final _builtArea = TextEditingController();
  final _bedrooms = TextEditingController(text: '0');
  final _bathrooms = TextEditingController(text: '0');
  final _year = TextEditingController();

  PropertyType _type = PropertyType.casa;
  PropertyOperation _operation = PropertyOperation.venta;
  Currency _currency = Currency.usd;
  PropertyStatus _status = PropertyStatus.pendiente;
  bool _garage = false;
  bool _pool = false;
  bool _garden = false;
  bool _featured = false;
  bool _approved = false;

  List<String> _existingPhotos = [];
  final List<String> _removedPhotos = [];
  final List<File> _newImages = [];
  File? _newVideo;
  bool _removeVideo = false;
  String? _existingVideo;
  bool _loading = false;
  bool _bootstrapping = true;

  bool get isEditing => widget.propertyId != null;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    if (!isEditing) {
      setState(() => _bootstrapping = false);
      return;
    }
    final property =
        await ref.read(propertyRepositoryProvider).getById(widget.propertyId!);
    if (property != null && mounted) {
      _title.text = property.title;
      _description.text = property.description;
      _price.text = property.price.toString();
      _city.text = property.city;
      _zone.text = property.zone;
      _address.text = property.address;
      _lat.text = property.latitude.toString();
      _lng.text = property.longitude.toString();
      _landArea.text = property.landArea.toString();
      _builtArea.text = property.builtArea.toString();
      _bedrooms.text = property.bedrooms.toString();
      _bathrooms.text = property.bathrooms.toString();
      _year.text = property.yearBuilt?.toString() ?? '';
      _type = property.type;
      _operation = property.operation;
      _currency = property.currency;
      _status = property.status;
      _garage = property.hasGarage;
      _pool = property.hasPool;
      _garden = property.hasGarden;
      _featured = property.isFeatured;
      _approved = property.isApproved;
      _existingPhotos = [...property.photos];
      _existingVideo = property.videoUrl;
    }
    if (mounted) setState(() => _bootstrapping = false);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _city.dispose();
    _zone.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    _landArea.dispose();
    _builtArea.dispose();
    _bedrooms.dispose();
    _bathrooms.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final files = await _picker.pickMultiImage(imageQuality: 85);
    if (files.isEmpty) return;
    setState(() {
      _newImages.addAll(files.map((e) => File(e.path)));
    });
  }

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      _newVideo = File(file.path);
      _removeVideo = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) {
      context.push('/login');
      return;
    }
    if (!user.role.canCreateProperty) {
      context.showSnack('No tienes permiso para registrar propiedades', isError: true);
      return;
    }

    setState(() => _loading = true);
    ref.read(uploadProgressProvider.notifier).state = 0;

    try {
      final base = Property(
        id: widget.propertyId ?? '',
        title: _title.text.trim(),
        description: _description.text.trim(),
        type: _type,
        operation: _operation,
        price: double.parse(_price.text.replaceAll(',', '.')),
        currency: _currency,
        city: _city.text.trim(),
        zone: _zone.text.trim(),
        address: _address.text.trim(),
        latitude: double.parse(_lat.text.replaceAll(',', '.')),
        longitude: double.parse(_lng.text.replaceAll(',', '.')),
        landArea: double.tryParse(_landArea.text.replaceAll(',', '.')) ?? 0,
        builtArea: double.tryParse(_builtArea.text.replaceAll(',', '.')) ?? 0,
        bedrooms: int.tryParse(_bedrooms.text) ?? 0,
        bathrooms: int.tryParse(_bathrooms.text) ?? 0,
        hasGarage: _garage,
        hasPool: _pool,
        hasGarden: _garden,
        yearBuilt: int.tryParse(_year.text),
        status: user.isAdmin ? _status : PropertyStatus.pendiente,
        photos: _existingPhotos,
        videoUrl: _existingVideo,
        agentId: user.isAdmin && isEditing
            ? (await ref.read(propertyRepositoryProvider).getById(widget.propertyId!))
                    ?.agentId ??
                user.id
            : user.id,
        agentName: user.name,
        agentPhone: user.phone,
        agentWhatsapp: user.whatsapp.isNotEmpty ? user.whatsapp : user.phone,
        isFeatured: user.isAdmin ? _featured : false,
        isApproved: user.isAdmin ? _approved : false,
      );

      final repo = ref.read(propertyRepositoryProvider);

      void onProgress(double p) {
        ref.read(uploadProgressProvider.notifier).state = p;
      }

      if (isEditing) {
        final existing = await repo.getById(widget.propertyId!);
        if (existing != null) {
          repo.assertCanEdit(user, existing);
        }
        await repo.update(
          property: base.copyWith(id: widget.propertyId!),
          newImages: _newImages,
          removedImageUrls: _removedPhotos,
          newVideo: _newVideo,
          removeVideo: _removeVideo,
          onProgress: onProgress,
        );
      } else {
        await repo.create(
          property: base,
          images: _newImages,
          video: _newVideo,
          onProgress: onProgress,
        );
      }

      ref.invalidate(recentPropertiesProvider);
      ref.invalidate(featuredPropertiesProvider);
      ref.invalidate(agentPropertiesProvider);
      ref.invalidate(dashboardStatsProvider);

      if (mounted) {
        context.showSnack(isEditing ? 'Propiedad actualizada' : 'Propiedad registrada');
        context.pop();
      }
    } on AppFailure catch (e) {
      if (mounted) context.showSnack(e.message, isError: true);
    } catch (e) {
      if (mounted) context.showSnack('$e', isError: true);
    } finally {
      ref.read(uploadProgressProvider.notifier).state = null;
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final progress = ref.watch(uploadProgressProvider);

    if (_bootstrapping) {
      return const Scaffold(body: LoadingView());
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar propiedad' : 'Nueva propiedad'),
      ),
      body: Column(
        children: [
          if (progress != null) UploadProgressBanner(progress: progress),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _title,
                    validator: (v) => Validators.required(v, 'Título'),
                    decoration: const InputDecoration(labelText: 'Título'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    maxLines: 4,
                    validator: (v) => Validators.required(v, 'Descripción'),
                    decoration: const InputDecoration(
                      labelText: 'Descripción',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<PropertyType>(
                    key: ValueKey('type_$_type'),
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: 'Tipo'),
                    items: PropertyType.values
                        .map((e) => DropdownMenuItem(value: e, child: Text(e.label)))
                        .toList(),
                    onChanged: (v) => setState(() => _type = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<PropertyOperation>(
                    key: ValueKey('op_$_operation'),
                    initialValue: _operation,
                    decoration: const InputDecoration(labelText: 'Operación'),
                    items: PropertyOperation.values
                        .map((e) => DropdownMenuItem(value: e, child: Text(e.label)))
                        .toList(),
                    onChanged: (v) => setState(() => _operation = v!),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _price,
                          validator: Validators.price,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Precio'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<Currency>(
                          key: ValueKey('cur_$_currency'),
                          initialValue: _currency,
                          decoration: const InputDecoration(labelText: 'Moneda'),
                          items: Currency.values
                              .map((e) => DropdownMenuItem(value: e, child: Text(e.symbol)))
                              .toList(),
                          onChanged: (v) => setState(() => _currency = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _city,
                    validator: (v) => Validators.required(v, 'Ciudad'),
                    decoration: const InputDecoration(labelText: 'Ciudad'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _zone,
                    validator: (v) => Validators.required(v, 'Zona'),
                    decoration: const InputDecoration(labelText: 'Zona'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    validator: (v) => Validators.required(v, 'Dirección'),
                    decoration: const InputDecoration(labelText: 'Dirección'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _lat,
                          validator: (v) => Validators.coordinate(v, 'Latitud'),
                          decoration: const InputDecoration(labelText: 'Latitud'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _lng,
                          validator: (v) => Validators.coordinate(v, 'Longitud'),
                          decoration: const InputDecoration(labelText: 'Longitud'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _landArea,
                          validator: Validators.positiveNumber,
                          decoration: const InputDecoration(labelText: 'Área terreno m²'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _builtArea,
                          validator: Validators.positiveNumber,
                          decoration: const InputDecoration(labelText: 'Área construida m²'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _bedrooms,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Dormitorios'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _bathrooms,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Baños'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _year,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Año'),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    title: const Text('Garaje'),
                    value: _garage,
                    onChanged: (v) => setState(() => _garage = v),
                  ),
                  SwitchListTile(
                    title: const Text('Piscina'),
                    value: _pool,
                    onChanged: (v) => setState(() => _pool = v),
                  ),
                  SwitchListTile(
                    title: const Text('Jardín'),
                    value: _garden,
                    onChanged: (v) => setState(() => _garden = v),
                  ),
                  if (user?.isAdmin == true) ...[
                    DropdownButtonFormField<PropertyStatus>(
                      key: ValueKey('status_$_status'),
                      initialValue: _status,
                      decoration: const InputDecoration(labelText: 'Estado'),
                      items: PropertyStatus.values
                          .map((e) => DropdownMenuItem(value: e, child: Text(e.label)))
                          .toList(),
                      onChanged: (v) => setState(() => _status = v!),
                    ),
                    SwitchListTile(
                      title: const Text('Destacada'),
                      value: _featured,
                      onChanged: (v) => setState(() => _featured = v),
                    ),
                    SwitchListTile(
                      title: const Text('Aprobada / publicada'),
                      value: _approved,
                      onChanged: (v) => setState(() => _approved = v),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text('Fotografías', style: context.texts.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ..._existingPhotos.map(
                        (url) => Stack(
                          children: [
                            SizedBox(
                              width: 88,
                              height: 88,
                              child: AppNetworkImage(url: url),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.all(4),
                                  minimumSize: const Size(28, 28),
                                ),
                                onPressed: () => setState(() {
                                  _existingPhotos.remove(url);
                                  _removedPhotos.add(url);
                                }),
                                icon: const Icon(Icons.close, size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ..._newImages.map(
                        (file) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(file, width: 88, height: 88, fit: BoxFit.cover),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.all(4),
                                  minimumSize: const Size(28, 28),
                                ),
                                onPressed: () => setState(() => _newImages.remove(file)),
                                icon: const Icon(Icons.close, size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickImages,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('Agregar fotos'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Video (opcional)', style: context.texts.titleMedium),
                  const SizedBox(height: 8),
                  if (_existingVideo != null && !_removeVideo && _newVideo == null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.videocam_outlined),
                      title: const Text('Video actual'),
                      trailing: IconButton(
                        onPressed: () => setState(() {
                          _removeVideo = true;
                          _existingVideo = null;
                        }),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  if (_newVideo != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.videocam),
                      title: Text(_newVideo!.path.split(Platform.pathSeparator).last),
                      trailing: IconButton(
                        onPressed: () => setState(() => _newVideo = null),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.video_call_outlined),
                    label: const Text('Subir video'),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(isEditing ? 'Guardar cambios' : 'Publicar propiedad'),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
