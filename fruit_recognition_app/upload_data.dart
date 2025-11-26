import 'package:cloud_firestore/cloud_firestore.dart';

void uploadFruitData() async {
  // 1. This is the JSON data you generated
  final Map<String, dynamic> fruitsData = {
    "apple_granny_smith": {
      "id": "apple_granny_smith",
      "name": "Apple - Granny Smith",
      "type": "Apple",
      "variety": "Granny Smith",
      "description": "Distinctly tart, lower sugar, and crisp.",
      "nutrition": {
        "per_100g": {
          "calories": 52,
          "carbohydrates": 13.8,
          "sugar": 9.6,
          "fiber": 2.8,
          "protein": 0.4,
          "fat": 0.2,
          "water_content": "85%"
        },
        "per_serving": {
          "size_description": "Medium Apple (~154g)",
          "calories": 80,
          "carbohydrates": 21,
          "sugar": 15,
          "fiber": 4.3,
          "protein": 0.7,
          "fat": 0.3,
          "water_content": "85%"
        }
      }
    },
    "apple_golden_delicious": {
      "id": "apple_golden_delicious",
      "name": "Apple - Golden Delicious",
      "type": "Apple",
      "variety": "Golden Delicious",
      "description": "Sweet, mellow flavor with softer flesh.",
      "nutrition": {
        "per_100g": {
          "calories": 57,
          "carbohydrates": 14.3,
          "sugar": 11.2,
          "fiber": 2.4,
          "protein": 0.3,
          "fat": 0.15,
          "water_content": "85%"
        },
        "per_serving": {
          "size_description": "Medium Apple (~154g)",
          "calories": 87,
          "carbohydrates": 22,
          "sugar": 17,
          "fiber": 3.7,
          "protein": 0.4,
          "fat": 0.2,
          "water_content": "85%"
        }
      }
    },
    "apple_red_delicious": {
      "id": "apple_red_delicious",
      "name": "Apple - Red Delicious",
      "type": "Apple",
      "variety": "Red Delicious",
      "description": "Mildly sweet with a thicker skin rich in antioxidants.",
      "nutrition": {
        "per_100g": {
          "calories": 59,
          "carbohydrates": 14.8,
          "sugar": 10.5,
          "fiber": 2.3,
          "protein": 0.3,
          "fat": 0.17,
          "water_content": "85%"
        },
        "per_serving": {
          "size_description": "Medium Apple (~154g)",
          "calories": 90,
          "carbohydrates": 22,
          "sugar": 16,
          "fiber": 3.5,
          "protein": 0.4,
          "fat": 0.2,
          "water_content": "85%"
        }
      }
    },
    "banana_cavendish": {
      "id": "banana_cavendish",
      "name": "Banana - Cavendish",
      "type": "Banana",
      "variety": "Cavendish",
      "description": "The standard global yellow banana.",
      "nutrition": {
        "per_100g": {
          "calories": 89,
          "carbohydrates": 22.8,
          "sugar": 12.2,
          "fiber": 2.6,
          "protein": 1.1,
          "fat": 0.3,
          "water_content": "75%"
        },
        "per_serving": {
          "size_description": "Medium Banana (~118g)",
          "calories": 105,
          "carbohydrates": 27,
          "sugar": 14,
          "fiber": 3.1,
          "protein": 1.3,
          "fat": 0.4,
          "water_content": "75%"
        }
      }
    },
    "banana_poovan": {
      "id": "banana_poovan",
      "name": "Banana - Poovan",
      "type": "Banana",
      "variety": "Poovan",
      "description": "Small, yellow Indian variety; denser and sweeter.",
      "nutrition": {
        "per_100g": {
          "calories": 90,
          "carbohydrates": 24,
          "sugar": 13.5,
          "fiber": 2.3,
          "protein": 1.2,
          "fat": 0.3,
          "water_content": "73%"
        },
        "per_serving": {
          "size_description": "Medium Banana (~80g)",
          "calories": 72,
          "carbohydrates": 19,
          "sugar": 11,
          "fiber": 1.8,
          "protein": 1.0,
          "fat": 0.2,
          "water_content": "73%"
        }
      }
    },
    "banana_red": {
      "id": "banana_red",
      "name": "Banana - Red",
      "type": "Banana",
      "variety": "Red",
      "description": "Thick skin, raspberry-like flavor, high in beta-carotene.",
      "nutrition": {
        "per_100g": {
          "calories": 95,
          "carbohydrates": 25,
          "sugar": 16,
          "fiber": 3,
          "protein": 1.3,
          "fat": 0.3,
          "water_content": "74%"
        },
        "per_serving": {
          "size_description": "Medium Banana (~100g)",
          "calories": 95,
          "carbohydrates": 25,
          "sugar": 16,
          "fiber": 3,
          "protein": 1.3,
          "fat": 0.3,
          "water_content": "74%"
        }
      }
    },
    "grape_black": {
      "id": "grape_black",
      "name": "Grape - Black",
      "type": "Grape",
      "variety": "Black",
      "description": "Sweet, seeded or seedless, high in resveratrol.",
      "nutrition": {
        "per_100g": {
          "calories": 69,
          "carbohydrates": 18,
          "sugar": 15.5,
          "fiber": 0.9,
          "protein": 0.7,
          "fat": 0.16,
          "water_content": "81%"
        },
        "per_serving": {
          "size_description": "1 Cup (~150g)",
          "calories": 104,
          "carbohydrates": 27,
          "sugar": 23,
          "fiber": 1.4,
          "protein": 1.1,
          "fat": 0.2,
          "water_content": "81%"
        }
      }
    },
    "grape_green": {
      "id": "grape_green",
      "name": "Grape - Green",
      "type": "Grape",
      "variety": "Green",
      "description": "Tart-sweet, generally slightly lower sugar than black/red.",
      "nutrition": {
        "per_100g": {
          "calories": 67,
          "carbohydrates": 17.3,
          "sugar": 14.8,
          "fiber": 0.8,
          "protein": 0.6,
          "fat": 0.16,
          "water_content": "81%"
        },
        "per_serving": {
          "size_description": "1 Cup (~150g)",
          "calories": 100,
          "carbohydrates": 26,
          "sugar": 22,
          "fiber": 1.2,
          "protein": 1.0,
          "fat": 0.2,
          "water_content": "81%"
        }
      }
    },
    "grape_red": {
      "id": "grape_red",
      "name": "Grape - Red",
      "type": "Grape",
      "variety": "Red",
      "description": "Sweet, crisp, high in anthocyanins.",
      "nutrition": {
        "per_100g": {
          "calories": 69,
          "carbohydrates": 18,
          "sugar": 15.5,
          "fiber": 0.9,
          "protein": 0.7,
          "fat": 0.16,
          "water_content": "81%"
        },
        "per_serving": {
          "size_description": "1 Cup (~150g)",
          "calories": 104,
          "carbohydrates": 27,
          "sugar": 23,
          "fiber": 1.4,
          "protein": 1.1,
          "fat": 0.2,
          "water_content": "81%"
        }
      }
    },
    "mango_kesar": {
      "id": "mango_kesar",
      "name": "Mango - Kesar",
      "type": "Mango",
      "variety": "Kesar",
      "description": "Very sweet, 'Queen of Mangoes', average size.",
      "nutrition": {
        "per_100g": {
          "calories": 75,
          "carbohydrates": 19,
          "sugar": 16,
          "fiber": 1.8,
          "protein": 0.8,
          "fat": 0.4,
          "water_content": "80%"
        },
        "per_serving": {
          "size_description": "Medium Fruit Pulp (~200g)",
          "calories": 150,
          "carbohydrates": 38,
          "sugar": 32,
          "fiber": 3.6,
          "protein": 1.6,
          "fat": 0.8,
          "water_content": "80%"
      }
    },
    "mango_alphonso": {
      "id": "mango_alphonso",
      "name": "Mango - Alphonso",
      "type": "Mango",
      "variety": "Alphonso",
      "description": "Rich, creamy, 'King of Mangoes', usually smaller fruit.",
      "nutrition": {
        "per_100g": {
          "calories": 70,
          "carbohydrates": 17,
          "sugar": 14.8,
          "fiber": 1.8,
          "protein": 0.8,
          "fat": 0.4,
          "water_content": "81%"
        },
        "per_serving": {
          "size_description": "Medium Fruit Pulp (~150g)",
          "calories": 105,
          "carbohydrates": 26,
          "sugar": 22,
          "fiber": 2.7,
          "protein": 1.2,
          "fat": 0.6,
          "water_content": "81%"
        }
      }
    },
    "mango_langra": {
      "id": "mango_langra",
      "name": "Mango - Langra",
      "type": "Mango",
      "variety": "Langra",
      "description": "Green-skinned, fibrous, very juicy.",
      "nutrition": {
        "per_100g": {
          "calories": 65,
          "carbohydrates": 17,
          "sugar": 14,
          "fiber": 1.8,
          "protein": 0.7,
          "fat": 0.4,
          "water_content": "82%"
        },
        "per_serving": {
          "size_description": "Medium Fruit Pulp (~200g)",
          "calories": 130,
          "carbohydrates": 34,
          "sugar": 28,
          "fiber": 3.6,
          "protein": 1.4,
          "fat": 0.8,
          "water_content": "82%"
        }
      }
    }
  }
  };

  final CollectionReference fruitsCollection =
      FirebaseFirestore.instance.collection('fruits');

  // Batch write for better performance
  WriteBatch batch = FirebaseFirestore.instance.batch();

  fruitsData.forEach((key, value) {
    DocumentReference docRef = fruitsCollection.doc(key);
    batch.set(docRef, value);
  });

  try {
    await batch.commit();
    print("✅ Successfully uploaded fruit details!");
  } catch (e) {
    print("❌ Error uploading data: $e");
  }
}