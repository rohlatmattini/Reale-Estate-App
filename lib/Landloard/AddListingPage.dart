import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:real_estate/Landloard/Landloard_MapPage.dart';
import '../MapPage.dart';
import '../Token.dart';
import 'dart:convert';

class AddListingPage extends StatefulWidget {
  final bool isUpdating;
  final String? listingId;
  final String? initialListingType;
  final Map<String, dynamic>? initialData;

  const AddListingPage({
    Key? key,
    this.isUpdating = false,
    this.listingId,
    this.initialListingType,
    this.initialData,
  }) : super(key: key);

  @override
  _AddListingPageState createState() => _AddListingPageState();
}

class _AddListingPageState extends State<AddListingPage> {
  late String listingType;
  String? propertyType;
  XFile? mainImage;
  List<XFile> additionalImages = [];
  final ImagePicker picker = ImagePicker();

  final TextEditingController locationController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController brandController = TextEditingController();
  final TextEditingController modelController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController yearController = TextEditingController();

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    listingType = widget.initialListingType ?? 'Property';
    if (widget.isUpdating && widget.initialData != null) {
      _loadInitialData();
    }
  }

  Future<void> _openMapForAddress(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => LandloardMapPage()),
    );

    if (result != null && result['address'] != null) {
      setState(() {
        addressController.text = result['address'];
      });
    }
  }

  Future<void> _openMapForCity(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => LandloardMapPage()),
    );

    if (result != null && result['address'] != null) {
      setState(() {
        cityController.text = result['address'];
      });
    }
  }

  void _loadInitialData() {
    if (listingType == 'Property') {
      propertyType = widget.initialData!['type']?.toLowerCase();
      titleController.text = widget.initialData!['title'] ?? '';
      descriptionController.text = widget.initialData!['description'] ?? '';
      locationController.text = widget.initialData!['city'] ?? '';
      addressController.text = widget.initialData!['address'] ?? '';
      priceController.text = widget.initialData!['price']?.toString() ?? '';
    } else {
      brandController.text = widget.initialData!['brand'] ?? '';
      modelController.text = widget.initialData!['model'] ?? '';
      yearController.text = widget.initialData!['year']?.toString() ?? '';
      cityController.text = widget.initialData!['city'] ?? '';
      priceController.text = widget.initialData!['price']?.toString() ?? '';
    }
  }

  Future<void> pickMainImage() async {
    try {
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() => mainImage = picked);
      }
    } catch (e) {
      _showErrorSnackbar('Failed to pick image: ${e.toString()}');
    }
  }

  Future<void> pickAdditionalImages() async {
    try {
      final picked = await picker.pickMultiImage();
      if (picked.isNotEmpty) {
        setState(() => additionalImages = picked);
      }
    } catch (e) {
      _showErrorSnackbar('Failed to pick images: ${e.toString()}');
    }
  }

  Future<void> _submitVehicle(bool isUpdate) async {
    final token = await Token.getToken();
    if (token == null) {
      _showErrorSnackbar('Authentication required');
      return;
    }

    if (brandController.text.trim().isEmpty ||
        modelController.text.trim().isEmpty ||
        yearController.text.trim().isEmpty ||
        cityController.text.trim().isEmpty ||
        priceController.text.trim().isEmpty ||
        (!isUpdate && mainImage == null)) {
      _showErrorSnackbar('Please fill all required fields');
      return;
    }

    setState(() => isLoading = true);

    try {
      final url = isUpdate
          ? '${Token.baseUrl1}/api/owner/vehicles/update/${widget.listingId}'
          : '${Token.baseUrl1}/api/owner/vehicles/store';

      final request = http.MultipartRequest(
        isUpdate ? 'POST' : 'POST',
        Uri.parse(url),
      );

      if (isUpdate) {
        request.fields['_method'] = 'PUT';
      }

      request.headers['Authorization'] = 'Bearer $token';
      request.fields.addAll({
        'brand': brandController.text.trim(),
        'model': modelController.text.trim(),
        'year': yearController.text.trim(),
        'price': priceController.text.trim(),
        'city': cityController.text.trim(),
      });

      if (mainImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('images[]', mainImage!.path),
        );
      }

      for (final image in additionalImages) {
        request.files.add(
          await http.MultipartFile.fromPath('images[]', image.path),
        );
      }

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        _showSuccessSnackbar(
          isUpdate ? 'Vehicle updated successfully' : 'Vehicle created successfully',
        );
        Navigator.of(context).pop(true);
      } else {
        throw Exception('${response.statusCode}: ${json.decode(responseBody)['message'] ?? 'Unknown error'}');
      }
    } catch (e) {
      _showErrorSnackbar('Error: ${e.toString()}');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _submitProperty(bool isUpdate) async {
    final token = await Token.getToken();
    if (token == null) {
      _showErrorSnackbar('Authentication required');
      return;
    }

    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty ||
        locationController.text.trim().isEmpty ||
        addressController.text.trim().isEmpty ||
        priceController.text.trim().isEmpty ||
        propertyType == null ||
        (!isUpdate && mainImage == null)) {
      _showErrorSnackbar('Please fill all required fields');
      return;
    }

    setState(() => isLoading = true);

    try {
      final url = isUpdate
          ? '${Token.baseUrl1}/api/owner/properties/update/${widget.listingId}'
          : '${Token.baseUrl1}/api/owner/properties/store';

      final request = http.MultipartRequest(
        isUpdate ? 'POST' : 'POST',
        Uri.parse(url),
      );

      if (isUpdate) {
        request.fields['_method'] = 'PUT';
      }

      request.headers['Authorization'] = 'Bearer $token';
      request.fields.addAll({
        'title': titleController.text.trim(),
        'description': descriptionController.text.trim(),
        'city': locationController.text.trim(),
        'address': addressController.text.trim(),
        'price': priceController.text.trim(),
        'type': propertyType!.toLowerCase(),
      });

      if (mainImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('images[]', mainImage!.path),
        );
      }

      for (final image in additionalImages) {
        request.files.add(
          await http.MultipartFile.fromPath('images[]', image.path),
        );
      }

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      print("Main image path: ${mainImage!.path}");

      if (response.statusCode == 200) {
        _showSuccessSnackbar(
          isUpdate ? 'Property updated successfully' : 'Property created successfully',
        );
        Navigator.of(context).pop(true);
      } else {
        throw Exception('${response.statusCode}: ${json.decode(responseBody)['message'] ?? 'Unknown error'}');
      }
    } catch (e) {
      _showErrorSnackbar('Error: ${e.toString()}');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isUpdating ? 'Update Listing'.tr : 'Add New Listing'.tr),
        backgroundColor: Colors.blueGrey,
        actions: widget.isUpdating
            ? [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: () {
              FocusScope.of(context).unfocus();
              listingType == 'Property'
                  ? _submitProperty(true)
                  : _submitVehicle(true);
            },
          ),
        ]
            : null,
      ),
      body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.all(8),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.isUpdating) ...[
                    Text('Select Listing Type:'.tr,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile(
                            title: Text('Car'.tr),
                            value: 'Car',
                            groupValue: listingType,
                            activeColor: Colors.deepOrangeAccent,
                            onChanged: (value) {
                              setState(() => listingType = value!);
                            },
                          ),
                        ),
                        Expanded(
                          child: RadioListTile(
                            title: Text('Property'.tr),
                            value: 'Property',
                            groupValue: listingType,
                            activeColor: Colors.deepOrangeAccent,
                            onChanged: (value) {
                              setState(() => listingType = value!);
                            },
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                  ],
                  Text('Main Image:'.tr,
                      style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  mainImage != null
                      ? Image.file(
                    File(mainImage!.path),
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                      : Container(
                    height: 150,
                    width: double.infinity,
                    color: Colors.grey[200],
                    child: Icon(
                      Icons.image,
                      size: 50,
                      color: Colors.grey[600],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: pickMainImage,
                    icon: Icon(Icons.upload, color: Colors.deepOrangeAccent),
                    label: Text('Select Main Image'.tr,
                        style: TextStyle(color: Colors.deepOrangeAccent)),
                  ),
                  SizedBox(height: 16),
                  Text('Additional Images:'.tr,
                      style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ElevatedButton.icon(
                    onPressed: pickAdditionalImages,
                    icon:
                    Icon(Icons.add_photo_alternate, color: Colors.deepOrangeAccent),
                    label: Text('Pick Additional Images'.tr,
                        style: TextStyle(color: Colors.deepOrangeAccent)),
                  ),
                  if (additionalImages.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: additionalImages
                          .map((img) => Image.file(
                        File(img.path),
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ))
                          .toList(),
                    ),
                  SizedBox(height: 16),
                  if (listingType == 'Car') ...[
                    TextFormField(
                      controller: brandController,
                      decoration: InputDecoration(
                        labelText: 'Brand'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: modelController,
                      decoration: InputDecoration(
                        labelText: 'Model'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: yearController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Year'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: cityController,
                      decoration: InputDecoration(
                        labelText: 'City'.tr,
                        border: OutlineInputBorder(),
                        suffixIcon: IconButton(
                            icon: Icon(Icons.location_on_rounded),
                            onPressed: () => _openMapForCity(context)),
                      ),
                      // تمت إزالة readOnly: true للسماح بالكتابة اليدوية
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Price'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ] else if (listingType == 'Property') ...[
                    DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      ),
                      value: propertyType,
                      hint: Text('Select Property Type'.tr),
                      items: ['Shop'.tr, 'Villa'.tr, 'Apartment'.tr]
                          .map((type) => DropdownMenuItem(
                        value: type.toLowerCase(),
                        child: Text(type),
                      ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          propertyType = value;
                        });
                      },
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Title'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: locationController,
                      decoration: InputDecoration(
                        labelText: 'City'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: addressController,
                      decoration: InputDecoration(
                        labelText: 'Address'.tr,
                        border: OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(Icons.map),
                          onPressed: () => _openMapForAddress(context),
                        ),
                      ),
                      // تمت إزالة readOnly: true للسماح بالكتابة اليدوية
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Price'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: descriptionController,
                      minLines: 4,
                      maxLines: null,
                      decoration: InputDecoration(
                        labelText: 'Description'.tr,
                        hintText: 'Write an attractive description...'.tr,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  SizedBox(height: 24),
                  if (!widget.isUpdating)
                    Center(
                      child: ElevatedButton(
                        onPressed: () => listingType == 'Car'
                            ? _submitVehicle(false)
                            : _submitProperty(false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[700],
                          padding: EdgeInsets.symmetric(
                              horizontal: 32, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                        ),
                        child: Text(
                          'Publish Listing'.tr,
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (isLoading)
            Container(
              color: Colors.black54,
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}