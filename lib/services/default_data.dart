import '../models/category.dart';
import '../models/product.dart';
import '../models/table_model.dart';
import '../models/inventory_item.dart';
import '../models/staff_member.dart';
import '../models/coupon.dart';

class DefaultData {
  static List<ItemCategory> getCategories() {
    return [
      ItemCategory(name: 'All', icon: '▦', displayOrder: 0),
      ItemCategory(name: 'Burger', icon: '🍔', image: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=200&auto=format&fit=crop&q=80', displayOrder: 1),
      ItemCategory(name: 'Sandwich', icon: '🥪', image: 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=200&auto=format&fit=crop&q=80', displayOrder: 2),
      ItemCategory(name: 'Pizza', icon: '🍕', image: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=200&auto=format&fit=crop&q=80', displayOrder: 3),
      ItemCategory(name: 'Shawarma', icon: '🌯', image: 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=200&auto=format&fit=crop&q=80', displayOrder: 4),
      ItemCategory(name: 'Veg Fried Snacks', icon: '🍟', image: 'https://images.unsplash.com/photo-1576107232684-1279f3908594?w=200&auto=format&fit=crop&q=80', displayOrder: 5),
      ItemCategory(name: 'Indo-Chinese Noodles', icon: '🍜', image: 'https://images.unsplash.com/photo-1612927601601-6638404737ce?w=200&auto=format&fit=crop&q=80', displayOrder: 6),
      ItemCategory(name: 'Fried Rice', icon: '🍚', image: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=200&auto=format&fit=crop&q=80', displayOrder: 7),
      ItemCategory(name: 'Manchurian Style', icon: '🍲', image: 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=200&auto=format&fit=crop&q=80', displayOrder: 8),
      ItemCategory(name: 'Fried Chicken', icon: '🍗', image: 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=200&auto=format&fit=crop&q=80', displayOrder: 9),
      ItemCategory(name: 'Waffles', icon: '🧇', image: 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=200&auto=format&fit=crop&q=80', displayOrder: 10),
      ItemCategory(name: 'Pop Waffle', icon: '🧇', image: 'https://images.unsplash.com/photo-1504387828636-abeb50778c0c?w=200&auto=format&fit=crop&q=80', displayOrder: 11),
      ItemCategory(name: 'Mocktails', icon: '🍹', image: 'https://images.unsplash.com/photo-1551024709-8f23befc6f87?w=200&auto=format&fit=crop&q=80', displayOrder: 12),
      ItemCategory(name: 'Falooda', icon: '🍧', image: 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=200&auto=format&fit=crop&q=80', displayOrder: 13),
      ItemCategory(name: 'Plain Scoops', icon: '🍨', image: 'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=200&auto=format&fit=crop&q=80', displayOrder: 14),
      ItemCategory(name: 'Milk Shakes', icon: '🥤', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=200&auto=format&fit=crop&q=80', displayOrder: 15),
      ItemCategory(name: 'Thick Shakes', icon: '🧋', image: 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=200&auto=format&fit=crop&q=80', displayOrder: 16),
    ];
  }

  static List<Product> getProducts() {
    return [
      // Burgers
      Product(id: 1, name: 'Veg Burger', category: 'Burger', price: 249, emoji: '🍔', image: 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=500&auto=format&fit=crop&q=80'),
      Product(id: 2, name: 'Paneer Burger', category: 'Burger', price: 315, emoji: '🍔', image: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=500&auto=format&fit=crop&q=80'),
      Product(id: 3, name: 'Chicken Burger', category: 'Burger', price: 332, emoji: '🍔', tag: 'Bestseller', image: 'https://images.unsplash.com/photo-1625813506062-0aeb1d7a094b?w=500&auto=format&fit=crop&q=80'),

      // Sandwiches
      Product(id: 4, name: 'Veg Sandwich', category: 'Sandwich', price: 232, emoji: '🥪', image: 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=500&auto=format&fit=crop&q=80'),
      Product(id: 5, name: 'Paneer Sandwich', category: 'Sandwich', price: 299, emoji: '🥪', image: 'https://images.unsplash.com/photo-1619096252214-ef06c45683e3?w=500&auto=format&fit=crop&q=80'),
      Product(id: 6, name: 'Chicken Sandwich', category: 'Sandwich', price: 315, emoji: '🥪', image: 'https://images.unsplash.com/photo-1553909489-cd47e0907980?w=500&auto=format&fit=crop&q=80'),

      // Pizzas
      Product(id: 7, name: 'Veg Pizza', category: 'Pizza', price: 315, emoji: '🍕', image: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=500&auto=format&fit=crop&q=80'),
      Product(id: 8, name: 'Cheese & Corn Pizza', category: 'Pizza', price: 299, emoji: '🍕', image: 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=500&auto=format&fit=crop&q=80'),
      Product(id: 9, name: 'Margherita Pizza', category: 'Pizza', price: 265, emoji: '🍕', image: 'https://images.unsplash.com/photo-1604382355076-af4b0eb60143?w=500&auto=format&fit=crop&q=80'),
      Product(id: 10, name: 'Paneer Pizza', category: 'Pizza', price: 382, emoji: '🍕', image: 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=500&auto=format&fit=crop&q=80'),
      Product(id: 11, name: 'Chicken Pizza', category: 'Pizza', price: 399, emoji: '🍕', tag: 'Bestseller', image: 'https://images.unsplash.com/photo-1593560708920-61dd98c46a4e?w=500&auto=format&fit=crop&q=80'),

      // Shawarma
      Product(id: 12, name: 'Chicken Shawarma', category: 'Shawarma', price: 249, emoji: '🌯', tag: 'Bestseller', image: 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=500&auto=format&fit=crop&q=80'),
      Product(id: 13, name: 'Sp Chicken Shawarma', category: 'Shawarma', price: 265, emoji: '🌯', image: 'https://images.unsplash.com/photo-1633321702518-7feccafb94d5?w=500&auto=format&fit=crop&q=80'),

      // Veg Fried Snacks
      Product(id: 14, name: 'Veg Spring Rolls', category: 'Veg Fried Snacks', price: 199, emoji: '🥢', image: 'https://images.unsplash.com/photo-1544025162-d76694265947?w=500&auto=format&fit=crop&q=80'),
      Product(id: 15, name: 'Paneer Spring Rolls', category: 'Veg Fried Snacks', price: 282, emoji: '🥢', image: 'https://images.unsplash.com/photo-1541544741938-0af808871cc0?w=500&auto=format&fit=crop&q=80'),
      Product(id: 16, name: 'Potato Shots', category: 'Veg Fried Snacks', price: 199, emoji: '🥔', image: 'https://images.unsplash.com/photo-1518013431117-eb1465fa5752?w=500&auto=format&fit=crop&q=80'),
      Product(id: 17, name: 'Veg Momos', category: 'Veg Fried Snacks', price: 199, emoji: '🥟', image: 'https://images.unsplash.com/photo-1625220194771-7ebdea0b70b9?w=500&auto=format&fit=crop&q=80'),
      Product(id: 18, name: 'French Fries', category: 'Veg Fried Snacks', price: 165, emoji: '🍟', isQuick: true, image: 'https://images.unsplash.com/photo-1576107232684-1279f3908594?w=500&auto=format&fit=crop&q=80'),
      Product(id: 19, name: 'Peri Peri French Fries', category: 'Veg Fried Snacks', price: 199, emoji: '🍟', image: 'https://images.unsplash.com/photo-1630384060421-cb20d0e0649d?w=500&auto=format&fit=crop&q=80'),
      Product(id: 20, name: 'Onion Rings (6P)', category: 'Veg Fried Snacks', price: 199, emoji: '🧅', image: 'https://images.unsplash.com/photo-1639024471285-0afc36585ab8?w=500&auto=format&fit=crop&q=80'),

      // Indo-Chinese Noodles
      Product(id: 21, name: 'Veg Noodles', category: 'Indo-Chinese Noodles', price: 249, emoji: '🍜', image: 'https://images.unsplash.com/photo-1612927601601-6638404737ce?w=500&auto=format&fit=crop&q=80'),
      Product(id: 22, name: 'Egg Noodles', category: 'Indo-Chinese Noodles', price: 299, emoji: '🍜', image: 'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=500&auto=format&fit=crop&q=80'),
      Product(id: 23, name: 'Veg Manchurian Noodles', category: 'Indo-Chinese Noodles', price: 299, emoji: '🍜', image: 'https://images.unsplash.com/photo-1585032226651-759b368d7246?w=500&auto=format&fit=crop&q=80'),
      Product(id: 24, name: 'Egg Manchurian Noodles', category: 'Indo-Chinese Noodles', price: 332, emoji: '🍜', image: 'https://images.unsplash.com/photo-1612927601601-6638404737ce?w=500&auto=format&fit=crop&q=80'),
      Product(id: 25, name: 'Chicken Noodles', category: 'Indo-Chinese Noodles', price: 332, emoji: '🍜', image: 'https://images.unsplash.com/photo-1585032226651-759b368d7246?w=500&auto=format&fit=crop&q=80'),
      Product(id: 26, name: 'Paneer Noodles', category: 'Indo-Chinese Noodles', price: 315, emoji: '🍜', image: 'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=500&auto=format&fit=crop&q=80'),

      // Fried Rice
      Product(id: 27, name: 'Veg Fried Rice', category: 'Fried Rice', price: 249, emoji: '🍚', image: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=500&auto=format&fit=crop&q=80'),
      Product(id: 28, name: 'Jeera Rice', category: 'Fried Rice', price: 249, emoji: '🍚', image: 'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=500&auto=format&fit=crop&q=80'),
      Product(id: 29, name: 'Egg Fried Rice', category: 'Fried Rice', price: 299, emoji: '🍚', image: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=500&auto=format&fit=crop&q=80'),
      Product(id: 30, name: 'Manchurian Fried Rice', category: 'Fried Rice', price: 299, emoji: '🍚', image: 'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=500&auto=format&fit=crop&q=80'),
      Product(id: 31, name: 'Egg Manchurian Fried Rice', category: 'Fried Rice', price: 332, emoji: '🍚', image: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=500&auto=format&fit=crop&q=80'),
      Product(id: 32, name: 'Chicken Fried Rice', category: 'Fried Rice', price: 332, emoji: '🍚', tag: 'Bestseller', image: 'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=500&auto=format&fit=crop&q=80'),
      Product(id: 33, name: 'Paneer Fried Rice', category: 'Fried Rice', price: 315, emoji: '🍚', image: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=500&auto=format&fit=crop&q=80'),
      Product(id: 34, name: 'Kaju Fried Rice', category: 'Fried Rice', price: 332, emoji: '🍚', image: 'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=500&auto=format&fit=crop&q=80'),
      Product(id: 35, name: 'Prawns Fried Rice', category: 'Fried Rice', price: 365, emoji: '🍚', image: 'https://images.unsplash.com/photo-1559847844-5315695dadae?w=500&auto=format&fit=crop&q=80'),

      // Manchurian Style
      Product(id: 36, name: 'Veg Manchurian', category: 'Manchurian Style', price: 249, emoji: '🍲', image: 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=500&auto=format&fit=crop&q=80'),
      Product(id: 37, name: 'Paneer Manchurian', category: 'Manchurian Style', price: 332, emoji: '🍲', image: 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=500&auto=format&fit=crop&q=80'),
      Product(id: 38, name: 'Egg Manchurian', category: 'Manchurian Style', price: 299, emoji: '🍲', image: 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=500&auto=format&fit=crop&q=80'),
      Product(id: 39, name: 'Chicken Manchurian', category: 'Manchurian Style', price: 399, emoji: '🍲', image: 'https://images.unsplash.com/photo-1527477321005-4d45d3c4bc05?w=500&auto=format&fit=crop&q=80'),
      Product(id: 40, name: 'Chilli Chicken', category: 'Manchurian Style', price: 415, emoji: '🍲', tag: 'Bestseller', image: 'https://images.unsplash.com/photo-1527477321005-4d45d3c4bc05?w=500&auto=format&fit=crop&q=80'),
      Product(id: 41, name: 'Chicken 65', category: 'Manchurian Style', price: 415, emoji: '🍲', image: 'https://images.unsplash.com/photo-1562967914-608f82629710?w=500&auto=format&fit=crop&q=80'),
      Product(id: 42, name: 'Loose Prawns', category: 'Manchurian Style', price: 432, emoji: '🍤', image: 'https://images.unsplash.com/photo-1559737558-245cb3874f67?w=500&auto=format&fit=crop&q=80'),
      Product(id: 43, name: 'Chilli Prawns', category: 'Manchurian Style', price: 449, emoji: '🍤', image: 'https://images.unsplash.com/photo-1559737558-245cb3874f67?w=500&auto=format&fit=crop&q=80'),
      Product(id: 44, name: 'Prawns 65', category: 'Manchurian Style', price: 449, emoji: '🍤', image: 'https://images.unsplash.com/photo-1559737558-245cb3874f67?w=500&auto=format&fit=crop&q=80'),

      // Fried Chicken
      Product(id: 45, name: 'Chicken Momos', category: 'Fried Chicken', price: 232, emoji: '🥟', image: 'https://images.unsplash.com/photo-1625220194771-7ebdea0b70b9?w=500&auto=format&fit=crop&q=80'),
      Product(id: 46, name: 'Chicken Spring Roll', category: 'Fried Chicken', price: 315, emoji: '🥢', image: 'https://images.unsplash.com/photo-1544025162-d76694265947?w=500&auto=format&fit=crop&q=80'),
      Product(id: 47, name: 'Chicken Nuggets (6P)', category: 'Fried Chicken', price: 249, emoji: '🍗', image: 'https://images.unsplash.com/photo-1562967914-608f82629710?w=500&auto=format&fit=crop&q=80'),
      Product(id: 48, name: 'Chicken Popcorn (Regular)', category: 'Fried Chicken', price: 265, emoji: '🍿', image: 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=500&auto=format&fit=crop&q=80'),
      Product(id: 49, name: 'Chicken Popcorn (Large)', category: 'Fried Chicken', price: 299, emoji: '🍿', image: 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=500&auto=format&fit=crop&q=80'),
      Product(id: 50, name: 'Full Wings (4pc)', category: 'Fried Chicken', price: 665, emoji: '🍗', image: 'https://images.unsplash.com/photo-1527477321005-4d45d3c4bc05?w=500&auto=format&fit=crop&q=80'),
      Product(id: 51, name: 'Chicken Lollypop (6pc)', category: 'Fried Chicken', price: 499, emoji: '🍗', image: 'https://images.unsplash.com/photo-1527477321005-4d45d3c4bc05?w=500&auto=format&fit=crop&q=80'),
      Product(id: 52, name: 'Crispy Prawns', category: 'Fried Chicken', price: 499, emoji: '🍤', image: 'https://images.unsplash.com/photo-1559737558-245cb3874f67?w=500&auto=format&fit=crop&q=80'),

      // Waffles & Pop Waffle
      Product(id: 53, name: 'Belgian Chocolate Waffle', category: 'Waffles', price: 232, emoji: '🧇', image: 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=500&auto=format&fit=crop&q=80'),
      Product(id: 54, name: 'Belgian Chocolate Pop Waffle', category: 'Pop Waffle', price: 115, emoji: '🧇', image: 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=500&auto=format&fit=crop&q=80'),
      Product(id: 55, name: 'Dark Chocolate Waffle', category: 'Waffles', price: 232, emoji: '🧇', image: 'https://images.unsplash.com/photo-1565958011703-44f9829ba187?w=500&auto=format&fit=crop&q=80'),
      Product(id: 56, name: 'Dark Chocolate Pop Waffle', category: 'Pop Waffle', price: 115, emoji: '🧇', image: 'https://images.unsplash.com/photo-1565958011703-44f9829ba187?w=500&auto=format&fit=crop&q=80'),
      Product(id: 57, name: 'Overload Waffle', category: 'Waffles', price: 232, emoji: '🧇', image: 'https://images.unsplash.com/photo-1504387828636-abeb50778c0c?w=500&auto=format&fit=crop&q=80'),
      Product(id: 58, name: 'Overload Pop Waffle', category: 'Pop Waffle', price: 115, emoji: '🧇', image: 'https://images.unsplash.com/photo-1504387828636-abeb50778c0c?w=500&auto=format&fit=crop&q=80'),
      Product(id: 59, name: 'Kitkat Whitty Waffle', category: 'Waffles', price: 232, emoji: '🧇', image: 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=500&auto=format&fit=crop&q=80'),
      Product(id: 60, name: 'Kitkat Whitty Pop Waffle', category: 'Pop Waffle', price: 115, emoji: '🧇', image: 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=500&auto=format&fit=crop&q=80'),
      Product(id: 61, name: 'Oreo Crumble Waffle', category: 'Waffles', price: 232, emoji: '🧇', image: 'https://images.unsplash.com/photo-1504387828636-abeb50778c0c?w=500&auto=format&fit=crop&q=80'),
      Product(id: 62, name: 'Oreo Crumble Pop Waffle', category: 'Pop Waffle', price: 115, emoji: '🧇', image: 'https://images.unsplash.com/photo-1504387828636-abeb50778c0c?w=500&auto=format&fit=crop&q=80'),
      Product(id: 63, name: 'Triple Chocolate Waffle', category: 'Waffles', price: 232, emoji: '🧇', image: 'https://images.unsplash.com/photo-1565958011703-44f9829ba187?w=500&auto=format&fit=crop&q=80'),
      Product(id: 64, name: 'Triple Chocolate Pop Waffle', category: 'Pop Waffle', price: 115, emoji: '🧇', image: 'https://images.unsplash.com/photo-1565958011703-44f9829ba187?w=500&auto=format&fit=crop&q=80'),
      Product(id: 65, name: 'White Chocolate Waffle', category: 'Waffles', price: 232, emoji: '🧇', image: 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=500&auto=format&fit=crop&q=80'),
      Product(id: 66, name: 'White Chocolate Pop Waffle', category: 'Pop Waffle', price: 115, emoji: '🧇', image: 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=500&auto=format&fit=crop&q=80'),

      // Mocktails & Shakes
      Product(id: 67, name: 'Mint Mojito', category: 'Mocktails', price: 199, emoji: '🍹', image: 'https://images.unsplash.com/photo-1551024709-8f23befc6f87?w=500&auto=format&fit=crop&q=80'),
      Product(id: 68, name: 'Blue Curaçao', category: 'Mocktails', price: 199, emoji: '🍹', image: 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?w=500&auto=format&fit=crop&q=80'),
      Product(id: 69, name: 'Strawberry Mocktail', category: 'Mocktails', price: 199, emoji: '🍹', image: 'https://images.unsplash.com/photo-1551024709-8f23befc6f87?w=500&auto=format&fit=crop&q=80'),
      Product(id: 70, name: 'Salt Soda', category: 'Mocktails', price: 149, emoji: '🥤', isQuick: true, image: 'https://images.unsplash.com/photo-1621263764928-df1444c5e859?w=500&auto=format&fit=crop&q=80'),

      // Falooda
      Product(id: 71, name: 'Vanilla Falooda', category: 'Falooda', price: 249, emoji: '🍨', image: 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=500&auto=format&fit=crop&q=80'),
      Product(id: 72, name: 'Strawberry Falooda', category: 'Falooda', price: 249, emoji: '🍨', image: 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=500&auto=format&fit=crop&q=80'),
      Product(id: 73, name: 'Butterscotch Falooda', category: 'Falooda', price: 282, emoji: '🍨', image: 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=500&auto=format&fit=crop&q=80'),
      Product(id: 74, name: 'Chocolate Falooda', category: 'Falooda', price: 282, emoji: '🍨', image: 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=500&auto=format&fit=crop&q=80'),
      Product(id: 75, name: 'American Dry Fruit Falooda', category: 'Falooda', price: 299, emoji: '🍨', image: 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=500&auto=format&fit=crop&q=80'),

      // Plain Scoops
      Product(id: 76, name: 'Vanilla Scoop', category: 'Plain Scoops', price: 115, emoji: '🍨', isQuick: true, image: 'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=500&auto=format&fit=crop&q=80'),
      Product(id: 77, name: 'Strawberry Scoop', category: 'Plain Scoops', price: 115, emoji: '🍨', image: 'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=500&auto=format&fit=crop&q=80'),
      Product(id: 78, name: 'Chocolate Scoop', category: 'Plain Scoops', price: 132, emoji: '🍨', image: 'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=500&auto=format&fit=crop&q=80'),
      Product(id: 79, name: 'Butterscotch Scoop', category: 'Plain Scoops', price: 132, emoji: '🍨', image: 'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=500&auto=format&fit=crop&q=80'),

      // Milk Shakes
      Product(id: 80, name: 'Vanilla Milkshake', category: 'Milk Shakes', price: 232, emoji: '🥤', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 81, name: 'Strawberry Milkshake', category: 'Milk Shakes', price: 232, emoji: '🥤', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 82, name: 'Chocolate Milkshake', category: 'Milk Shakes', price: 249, emoji: '🥤', image: 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=500&auto=format&fit=crop&q=80'),
      Product(id: 83, name: 'Butterscotch Milkshake', category: 'Milk Shakes', price: 249, emoji: '🥤', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 84, name: 'Nuts Milkshake', category: 'Milk Shakes', price: 265, emoji: '🥤', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 85, name: 'Oreo Milkshake', category: 'Milk Shakes', price: 265, emoji: '🥤', image: 'https://images.unsplash.com/photo-1541658016709-82535e94bc69?w=500&auto=format&fit=crop&q=80'),
      Product(id: 86, name: 'KitKat Milkshake', category: 'Milk Shakes', price: 265, emoji: '🥤', image: 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=500&auto=format&fit=crop&q=80'),

      // Thick Shakes
      Product(id: 87, name: 'Vanilla Thickshake', category: 'Thick Shakes', price: 249, emoji: '🧋', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 88, name: 'Strawberry Thickshake', category: 'Thick Shakes', price: 249, emoji: '🧋', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 89, name: 'Chocolate Thickshake', category: 'Thick Shakes', price: 265, emoji: '🧋', tag: 'Bestseller', image: 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=500&auto=format&fit=crop&q=80'),
      Product(id: 90, name: 'Butterscotch Thickshake', category: 'Thick Shakes', price: 265, emoji: '🧋', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 91, name: 'Nuts Thickshake', category: 'Thick Shakes', price: 282, emoji: '🧋', image: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=500&auto=format&fit=crop&q=80'),
      Product(id: 92, name: 'Oreo Thickshake', category: 'Thick Shakes', price: 282, emoji: '🧋', image: 'https://images.unsplash.com/photo-1541658016709-82535e94bc69?w=500&auto=format&fit=crop&q=80'),
      Product(id: 93, name: 'KitKat Thickshake', category: 'Thick Shakes', price: 282, emoji: '🧋', image: 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=500&auto=format&fit=crop&q=80'),
    ];
  }

  static List<RestaurantTable> getTables() {
    return [
      RestaurantTable(name: 'T1', status: 'Available', seats: 4),
      RestaurantTable(name: 'T2', status: 'Available', seats: 4),
      RestaurantTable(name: 'T3', status: 'Available', seats: 2),
      RestaurantTable(name: 'T4', status: 'Available', seats: 6),
      RestaurantTable(name: 'T5', status: 'Available', seats: 4),
      RestaurantTable(name: 'T6', status: 'Available', seats: 4),
      RestaurantTable(name: 'T7', status: 'Available', seats: 4),
      RestaurantTable(name: 'T8', status: 'Available', seats: 8),
    ];
  }

  static List<InventoryItem> getInventory() {
    return [
      InventoryItem(name: 'Chicken', qty: 12.0, unit: 'kg', reorderLevel: 5.0),
      InventoryItem(name: 'Paneer', qty: 5.0, unit: 'kg', reorderLevel: 3.0),
      InventoryItem(name: 'Rice', qty: 25.0, unit: 'kg', reorderLevel: 10.0),
      InventoryItem(name: 'Cooking Oil', qty: 8.0, unit: 'L', reorderLevel: 4.0),
      InventoryItem(name: 'Burger Buns', qty: 30.0, unit: 'pcs', reorderLevel: 15.0),
      InventoryItem(name: 'Waffle Flour', qty: 6.0, unit: 'kg', reorderLevel: 3.0),
      InventoryItem(name: 'Chocolate Sauce', qty: 4.0, unit: 'L', reorderLevel: 2.0),
    ];
  }

  static List<StaffMember> getStaff() {
    return [];
  }

  static List<CouponModel> getCoupons() {
    final now = DateTime.now();
    final in30Days = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final in5Days = DateTime.now().add(const Duration(days: 5));
    final in5DaysStr = '${in5Days.year}-${in5Days.month.toString().padLeft(2, '0')}-${in5Days.day.toString().padLeft(2, '0')}';

    return [
      CouponModel(code: 'WELCOME10', discount: 10, minOrder: 300, status: 'Active', expiryDate: in30Days, occasion: 'Welcome 10%'),
      CouponModel(code: 'FLAT15', discount: 15, minOrder: 600, status: 'Active', expiryDate: in5DaysStr, occasion: 'Festival Special'),
      CouponModel(code: 'FAMILY20', discount: 20, minOrder: 1200, status: 'Active', occasion: 'Weekend Offer'),
    ];
  }
}
