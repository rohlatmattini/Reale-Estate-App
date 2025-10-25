import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:real_estate/Landloard/AddListingPage.dart';
import 'package:real_estate/Token.dart';
import '../Star_Rating.dart';
import 'Lists_Landloard/Car_item_info.dart';
import 'Lists_Landloard/Property_item_info.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class Owner_DetailsCar extends StatefulWidget {
  final int id;

  Owner_DetailsCar(this.id);

  @override
  _DetailsState createState() => _DetailsState();
}

class _DetailsState extends State<Owner_DetailsCar> {
  late double value = 0.0;
  int currentIndex = 0;
  final double _dragSensitivity = 15.0;
  bool isLoading = true;
  String errorMessage = '';
  CarItemInfo? carItem;

  @override
  void initState() {
    super.initState();
    get_Car_itemInfo();
  }

  String _getFullImageUrl(String imagePath) {
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }
    if (imagePath.startsWith('/')) {
      imagePath = imagePath.substring(1);
    }
    return '${Token.baseUrl1}/$imagePath';
  }

  void _showDeleteConfirmationDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Confirm Delete"),
          content: Text("Are you sure you want to delete this car?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                deleteCar();
              },
              child: Text("Delete", style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> get_Car_itemInfo() async {
    final token = await Token.getToken();
    if (token == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'Authentication required';
      });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/owner/vehicles/show/${widget.id}'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('Car Info API Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        setState(() {
          carItem = CarItemInfo.fromJson(jsonData);
          isLoading = false;
        });
      } else {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Failed to load car');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Error loading property: ${e.toString()}';
      });
    }
  }

  Future<void> deleteCar() async {
    final token = await Token.getToken();
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Authentication required')),
      );
      return;
    }

    try {
      final response = await http.delete(
        Uri.parse('${Token.baseUrl1}/api/owner/vehicles/delete/${widget.id}'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('Delete Car API Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Car deleted successfully")),
        );
        Navigator.of(context).pop(true);
      } else {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Failed to delete car');
      }
    }  catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error deleting property: ${e.toString()}")),
      );
    }
  }


  void _next() {
    if (carItem == null || carItem!.images.isEmpty || carItem!.images.length <= 1) return;
    setState(() {
      currentIndex = (currentIndex + 1) % carItem!.images.length;
    });
  }

  void _prev() {
    if (carItem == null || carItem!.images.isEmpty || carItem!.images.length <= 1) return;
    setState(() {
      currentIndex = (currentIndex - 1 + carItem!.images.length) % carItem!.images.length;
    });
  }

  List<Widget> _buildIndicator() {
    if (carItem == null || carItem!.images.isEmpty || carItem!.images.length <= 1) return [];

    return List.generate(
      carItem!.images.length,
          (index) => GestureDetector(
        onTap: () => setState(() => currentIndex = index),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          width: currentIndex == index ? 12 : 8,
          height: currentIndex == index ? 12 : 8,
          margin: EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: currentIndex == index
                ? Colors.white
                : Colors.white.withOpacity(0.5),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorMessage.isNotEmpty || carItem == null) {
      return Scaffold(
        body: Center(
          child: Text(
            errorMessage.isEmpty ? 'Property not found' : errorMessage,
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 400,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (carItem!.images.isNotEmpty)
                    GestureDetector(
                      onHorizontalDragUpdate: (details) {
                        if (details.delta.dx > _dragSensitivity) {
                          _prev();
                        } else if (details.delta.dx < -_dragSensitivity) {
                          _next();
                        }
                      },
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: 300),
                        child: Image.network(
                          key: ValueKey<String>(_getFullImageUrl(carItem!.images[currentIndex])),
                          _getFullImageUrl(carItem!.images[currentIndex]),
                          fit: BoxFit.cover,
                          headers: {
                            'Authorization': 'bearer ${Token.getToken()}'
                          },
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                    : null,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              Center(child: Icon(Icons.broken_image, size: 100, color: Colors.grey)),
                        ),
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                      ),
                    )
                  else
                    Container(
                      color: Colors.grey[200],
                      child: Center(
                        child: Icon(Icons.image_not_supported, size: 100, color: Colors.grey),
                      ),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withOpacity(0.6),
                          Colors.transparent
                        ],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                  ),
                  if (carItem!.images.length > 1)
                    Positioned(
                      bottom: 20,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: _buildIndicator(),
                      ),
                    ),
                ],
              ),
            ),
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios_new),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(10),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                top: 16.0,
                bottom: 100.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    carItem?.brand ?? 'No type',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 20,
                        color: Colors.deepOrangeAccent,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          "${carItem?.city ?? 'No city'}  /  ${carItem?.city ?? 'No address'}",
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.attach_money_sharp, color: Colors.deepOrangeAccent),
                      SizedBox(width: 5),
                      Text(
                        carItem?.price ?? '0',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    carItem?.model ?? 'No title',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    carItem?.year ?? 'No description',
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 20.0),
        child: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          height: 70,
          child: FloatingActionButton.extended(
            onPressed: () {},
            backgroundColor: Colors.black.withAlpha(200),
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            label: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.all(Radius.circular(20))),
                  child: MaterialButton(
                      onPressed: () {
                        _showDeleteConfirmationDialog();
                      },
                      child: Text("Delete", style: TextStyle(color: Colors.white))),
                ),
                SizedBox(width: 10),
                Container(
                  decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.all(Radius.circular(20))),
                  child: MaterialButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => AddListingPage(
                              isUpdating: true,
                              listingId: widget.id.toString(),
                              initialListingType: 'Car',
                              initialData: {
                                'brand': carItem?.brand,
                                'model': carItem?.model,
                                'year': carItem?.year,
                                'city': carItem?.city,
                                'address': carItem?.city ?? '',
                                'price': carItem?.price,
                              },
                            ),
                          ),
                        ).then((updated) {
                          if (updated == true) {
                            get_Car_itemInfo(); // Refresh data after update
                          }
                        });
                      },
                      child: Text("Modify", style: TextStyle(color: Colors.white))),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}