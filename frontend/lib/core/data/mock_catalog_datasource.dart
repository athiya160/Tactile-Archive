import '../../features/home/domain/entities/book.dart';

class MockCatalogDataSource {
  static const List<String> categories = [
    'All Books',
    'Fiction',
    'Non-fiction',
    'Textbooks',
    'Poetry',
    'Rare Finds',
    'Technology',
    'Philosophy',
    'Science Fiction',
    'Romance',
  ];

  static List<Book> books = [
    // 1. Window into Dawn (Donate / Free) - Featured in Community Catalog
    const Book(
      id: 'window-into-dawn',
      title: 'Window into Dawn',
      author: 'Sarah Penrose',
      coverUrl: 'assets/books/window_into_dawn.jpg',
      categories: ['Non-fiction', 'Literature', 'All Books'],
      listingType: ListingType.donate,
      rating: 4.9,
      price: 0.0,
      description:
          'A luminous collection of essays and reflections capturing quiet morning observations, meditative encounters with the natural world, and introspective musings.',
      edition: '1st Edition',
      pages: '228',
      publisher: 'Meridian Publishing',
      language: 'English',
      isStaffPick: false,
      totalReviews: 86,
      stock: 3,
    ),

    // 2. Synthesis: The AI Era (For Sale) - Featured in Community Catalog
    const Book(
      id: 'synthesis-ai-era',
      title: 'Synthesis: The AI Era',
      author: 'D. Sterling',
      coverUrl: 'assets/books/synthesis_ai_era.jpg',
      categories: ['Technology', 'Science Fiction', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.8,
      price: 18.50,
      originalPrice: 22.50,
      discountPercentage: 18.0,
      description:
          'A rigorous examination of synthetic intelligence, algorithmic culture, and the cognitive evolution of mankind in the modern technological epoch.',
      edition: 'Revised Hardcover',
      pages: '412',
      publisher: 'Cyberne Press',
      language: 'English',
      isStaffPick: false,
      totalReviews: 142,
      stock: 5,
    ),

    // 3. The Sea of Stars (For Rent) - Featured in Community Catalog
    const Book(
      id: 'the-sea-of-stars',
      title: 'The Sea of Stars',
      author: 'Elena Vance',
      coverUrl: 'assets/books/sea_of_stars.jpg',
      categories: ['Fiction', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.8,
      price: 1.50,
      originalPrice: 1.80,
      discountPercentage: 20.0,
      description:
          'A poetic maritime journey through cosmic cartography and forgotten stellar navigations across the edge of the known universe.',
      edition: '1st Edition',
      pages: '312',
      publisher: 'Archipelago House',
      language: 'English',
      isStaffPick: false,
      totalReviews: 114,
      stock: 4,
    ),

    // 4. Crimson Leaves (For Sale) - Featured in Community Catalog
    const Book(
      id: 'crimson-leaves',
      title: 'Crimson Leaves',
      author: 'Marcus Gray',
      coverUrl: 'assets/books/crimson_leaves.jpg',
      categories: ['Fiction', 'Poetry', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.7,
      price: 12.00,
      originalPrice: 18.00,
      discountPercentage: 33.0,
      description:
          'An evocative anthology chronicling memory, autumnal nostalgia, and human longing woven through lyrical prose and rich imagery.',
      edition: 'Clothbound Collector',
      pages: '264',
      publisher: 'Oak & Ash Press',
      language: 'English',
      isStaffPick: false,
      totalReviews: 95,
      stock: 2,
    ),

    // 5. Calculus & Craft (For Rent) - Featured in Community Catalog
    const Book(
      id: 'calculus-and-craft',
      title: 'Calculus & Craft',
      author: 'Prof. Leo Aris',
      coverUrl: 'assets/books/calculus_and_craft.jpg',
      categories: ['Textbooks', 'Technology', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.9,
      price: 3.00,
      originalPrice: 3.50,
      discountPercentage: 15.0,
      description:
          'Bridging pure mathematical analysis with classical engineering, typography, and functional craftsmanship for serious scholars.',
      edition: 'Academic 3rd Edition',
      pages: '580',
      publisher: 'Cambridge Academic Texts',
      language: 'English',
      isStaffPick: false,
      totalReviews: 210,
      stock: 6,
    ),

    // 6. The Architect of Forgotten Dreams (Staff Pick / Hero Book)
    const Book(
      id: 'architect-forgotten-dreams',
      title: 'The Architect of Forgotten Dreams',
      author: 'Julian Thorne',
      coverUrl: 'assets/books/hero_architect.jpg',
      categories: ['Fiction', 'Staff Pick', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.95,
      price: 2.00,
      originalPrice: 3.00,
      discountPercentage: 33.0,
      description:
          'A sweeping narrative that bridges the gap between historical fact and ethereal fantasy. Perfect for quiet afternoons in the archive.',
      edition: 'Collector’s First Issue',
      pages: '448',
      publisher: 'The Bodleian Archival Press',
      language: 'English',
      isStaffPick: true,
      totalReviews: 320,
      stock: 8,
    ),

    // 7. Whispers of the Ancient Vellum (Staff Pick / Antique Archive)
    const Book(
      id: 'whispers-ancient-vellum',
      title: 'Whispers of the Ancient Vellum',
      author: 'Elias Thorne',
      coverUrl: 'assets/books/whispers_ancient_vellum.jpg',
      categories: ['Rare Finds', 'Philosophy', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.9,
      price: 2.50,
      description:
          'A profound exploration into the tactile history of forgotten binding techniques, antique manuscript preservation, and early literary craftsmanship.',
      edition: '1st / 1924',
      pages: '342 Heavy Stock',
      publisher: 'The Oxford Guild',
      language: 'English (Old Variant)',
      isStaffPick: true,
      totalReviews: 178,
      stock: 2,
    ),

    // 8. The Shadow of the Wind (Staff Pick / Gothic Classic)
    const Book(
      id: 'shadow-of-wind',
      title: 'The Shadow of the Wind',
      author: 'Carlos Ruiz Zafón',
      coverUrl: 'assets/books/shadow_of_wind.jpg',
      categories: ['Fiction', 'Mystery & Thriller', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.8,
      price: 4.50,
      description:
          "Set in post-war Barcelona's Cemetery of Forgotten Books, this gothic mystery echoes with romance, rare manuscripts, and haunting intrigue.",
      edition: 'Special Illustrated Edition',
      pages: '487',
      publisher: 'Penguin Books',
      language: 'English',
      isStaffPick: true,
      totalReviews: 248,
      stock: 4,
    ),

    // 9. The Great Gatsby
    const Book(
      id: 'the-great-gatsby',
      title: 'The Great Gatsby',
      author: 'F. Scott Fitzgerald',
      coverUrl: 'assets/books/the_great_gatsby.jpg',
      categories: ['Fiction', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.8,
      price: 9.99,
      description:
          'A portrait of the Jazz Age in all its decadence and excess, Gatsby explores the disillusionment of the American Dream.',
      edition: 'Scribner Classic',
      pages: '180',
      publisher: 'Scribner',
      language: 'English',
      totalReviews: 195,
      stock: 5,
    ),

    // 10. Stoner
    const Book(
      id: 'stoner',
      title: 'Stoner',
      author: 'John Williams',
      coverUrl: 'assets/books/stoner.jpg',
      categories: ['Fiction', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.7,
      price: 2.20,
      description:
          'A quiet, unheralded life rendered with utter perfection. The story of an unassuming Midwestern academic and his devotion to literature.',
      edition: 'NYRB Classics',
      pages: '288',
      publisher: 'New York Review Books',
      language: 'English',
      totalReviews: 89,
      stock: 3,
    ),

    // 11. Circe
    const Book(
      id: 'circe',
      title: 'Circe',
      author: 'Madeline Miller',
      coverUrl: 'assets/books/circe.jpg',
      categories: ['Fiction', 'Romance', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.9,
      price: 14.50,
      description:
          'In the house of Helios, god of the sun and mightiest of the Titans, a daughter is born who finds herself possessing the craft of witchcraft.',
      edition: '1st Edition',
      pages: '393',
      publisher: 'Little, Brown and Company',
      language: 'English',
      totalReviews: 312,
      stock: 4,
    ),

    // 12. Kafka on the Shore
    const Book(
      id: 'kafka-on-the-shore',
      title: 'Kafka on the Shore',
      author: 'Haruki Murakami',
      coverUrl: 'assets/books/kafka_on_the_shore.jpg',
      categories: ['Fiction', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.8,
      price: 3.50,
      description:
          'A tour de force of metaphysical reality comprising two remarkable characters: a teenage runaway and an aging simpleton who can talk to cats.',
      edition: 'Vintage International',
      pages: '467',
      publisher: 'Vintage',
      language: 'English',
      totalReviews: 164,
      stock: 5,
    ),

    // 13. The Goldfinch
    const Book(
      id: 'the-goldfinch',
      title: 'The Goldfinch',
      author: 'Donna Tartt',
      coverUrl: 'assets/books/the_goldfinch.jpg',
      categories: ['Fiction', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.7,
      price: 16.00,
      description:
          'Theo Decker, a thirteen-year-old New Yorker, miraculously survives an accident that kills his mother, leading him into the shadowy world of antique art.',
      edition: 'Hardcover 1st Edition',
      pages: '771',
      publisher: 'Little, Brown',
      language: 'English',
      totalReviews: 275,
      stock: 3,
    ),

    // 14. The Alchemist
    const Book(
      id: 'the-alchemist',
      title: 'The Alchemist',
      author: 'Paulo Coelho',
      coverUrl: 'assets/books/the_alchemist.jpg',
      categories: ['Fiction', 'Philosophy', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.8,
      price: 1.80,
      description:
          'The mystical story of Santiago, an Andalusian shepherd boy who yearns to travel in search of a worldly treasure.',
      edition: '25th Anniversary Edition',
      pages: '197',
      publisher: 'HarperOne',
      language: 'English',
      totalReviews: 420,
      stock: 7,
    ),

    // 15. A Moveable Feast
    const Book(
      id: 'a-moveable-feast',
      title: 'A Moveable Feast',
      author: 'Ernest Hemingway',
      coverUrl: 'assets/books/a_moveable_feast.jpg',
      categories: ['Non-fiction', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.6,
      price: 2.00,
      description:
          'Hemingway’s classic memoir of Paris in the 1920s, capturing the golden age of American expatriate writers with tenderness and vigor.',
      edition: 'Restored Edition',
      pages: '240',
      publisher: 'Scribner',
      language: 'English',
      totalReviews: 76,
      stock: 4,
    ),

    // 16. Notes from Underground
    const Book(
      id: 'notes-from-underground',
      title: 'Notes from Underground',
      author: 'Fyodor Dostoevsky',
      coverUrl: 'assets/books/notes_from_underground.jpg',
      categories: ['Fiction', 'Philosophy', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.7,
      price: 10.50,
      description:
          'A devastating self-portrait of an alienated, bitter former civil servant living in St. Petersburg, pioneering existential literature.',
      edition: 'Vintage Classics',
      pages: '160',
      publisher: 'Vintage',
      language: 'English',
      totalReviews: 153,
      stock: 5,
    ),

    // 17. The Waste Land (Donate / Free)
    const Book(
      id: 'the-waste-land',
      title: 'The Waste Land',
      author: 'T.S. Eliot',
      coverUrl: 'assets/books/book1.jpg',
      categories: ['Poetry', 'All Books'],
      listingType: ListingType.donate,
      rating: 4.9,
      price: 0.0,
      description:
          'One of the most important 20th-century poems, expressing the disillusionment and psychic fracture of the post-WWI generation.',
      edition: 'Faber & Faber 1st Edition',
      pages: '64',
      publisher: 'Faber & Faber',
      language: 'English',
      totalReviews: 92,
      stock: 2,
    ),

    // 18. The Philosophy of Silence
    const Book(
      id: 'philosophy-of-silence',
      title: 'The Philosophy of Silence',
      author: 'Archival Curators',
      coverUrl: 'assets/books/philosophy_of_silence.jpg',
      categories: ['Philosophy', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.8,
      price: 42.00,
      description:
          'A rare treatise meditating on stillness, contemplation, monastic traditions, and the lost craft of quiet concentration.',
      edition: 'Archive Folio',
      pages: '310',
      publisher: 'The Tactile Archive',
      language: 'English',
      totalReviews: 45,
      stock: 2,
    ),

    // 19. Ephemeral Architecture
    const Book(
      id: 'ephemeral-architecture',
      title: 'Ephemeral Architecture',
      author: 'Studio Nocturne',
      coverUrl: 'assets/books/ephemeral_architecture.jpg',
      categories: ['Textbooks', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.5,
      price: 8.50,
      description:
          'A photographic and analytical study of temporary pavilions, nomadic structures, and transient spatial installations.',
      edition: 'Monograph Series',
      pages: '280',
      publisher: 'Form & Space',
      language: 'English',
      totalReviews: 38,
      stock: 3,
    ),

    // 20. Meditations
    const Book(
      id: 'meditations',
      title: 'Meditations',
      author: 'Marcus Aurelius',
      coverUrl: 'assets/books/meditations.jpg',
      categories: ['Philosophy', 'Non-fiction', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.9,
      price: 24.00,
      description:
          'Personal reflections by the Roman Emperor Marcus Aurelius offering timeless Stoic wisdom on duty, resilience, and inner tranquility.',
      edition: 'Modern Library Edition',
      pages: '254',
      publisher: 'Modern Library',
      language: 'English',
      totalReviews: 310,
      stock: 6,
    ),

    // Backward-compatibility aliases for legacy ID Lookups ('1', '2', '3', '4', '5')
    const Book(
      id: '1',
      title: 'Window into Dawn',
      author: 'Sarah Penrose',
      coverUrl: 'assets/books/window_into_dawn.jpg',
      categories: ['Non-fiction', 'Literature', 'All Books'],
      listingType: ListingType.donate,
      rating: 4.9,
      price: 0.0,
      description:
          'A luminous collection of essays and reflections capturing quiet morning observations, meditative encounters with the natural world, and introspective musings.',
      edition: '1st Edition',
      pages: '228',
      publisher: 'Meridian Publishing',
      language: 'English',
      totalReviews: 86,
    ),
    const Book(
      id: '2',
      title: 'Synthesis: The AI Era',
      author: 'D. Sterling',
      coverUrl: 'assets/books/synthesis_ai_era.jpg',
      categories: ['Technology', 'Science Fiction', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.8,
      price: 18.50,
      originalPrice: 22.50,
      discountPercentage: 18.0,
      description:
          'A rigorous examination of synthetic intelligence, algorithmic culture, and the cognitive evolution of mankind.',
      edition: 'Revised Hardcover',
      pages: '412',
      publisher: 'Cyberne Press',
      language: 'English',
      totalReviews: 142,
    ),
    const Book(
      id: '3',
      title: 'The Sea of Stars',
      author: 'Elena Vance',
      coverUrl: 'assets/books/sea_of_stars.jpg',
      categories: ['Fiction', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.8,
      price: 1.50,
      originalPrice: 1.80,
      discountPercentage: 20.0,
      description:
          'A poetic maritime journey through cosmic cartography and forgotten stellar navigations.',
      edition: '1st Edition',
      pages: '312',
      publisher: 'Archipelago House',
      language: 'English',
      totalReviews: 114,
    ),
    const Book(
      id: '4',
      title: 'Crimson Leaves',
      author: 'Marcus Gray',
      coverUrl: 'assets/books/crimson_leaves.jpg',
      categories: ['Fiction', 'Poetry', 'All Books'],
      listingType: ListingType.forSale,
      rating: 4.7,
      price: 12.00,
      originalPrice: 18.00,
      discountPercentage: 33.0,
      description:
          'An evocative anthology chronicling memory, autumnal nostalgia, and human longing.',
      edition: 'Clothbound Collector',
      pages: '264',
      publisher: 'Oak & Ash Press',
      language: 'English',
      totalReviews: 95,
    ),
    const Book(
      id: '5',
      title: 'Calculus & Craft',
      author: 'Prof. Leo Aris',
      coverUrl: 'assets/books/calculus_and_craft.jpg',
      categories: ['Textbooks', 'Technology', 'All Books'],
      listingType: ListingType.forRent,
      rating: 4.9,
      price: 3.00,
      originalPrice: 3.50,
      discountPercentage: 15.0,
      description:
          'Bridging pure mathematical analysis with classical engineering, typography, and functional craftsmanship.',
      edition: 'Academic 3rd Edition',
      pages: '580',
      publisher: 'Cambridge Academic Texts',
      language: 'English',
      totalReviews: 210,
    ),
  ];

  /// Distinct curated catalog entries (excluding legacy numeric ID aliases).
  static List<Book> get uniqueBooks =>
      books.where((b) => int.tryParse(b.id) == null).toList();

  /// Looks up a mock book by slug ID or 1-based numeric string ID.
  static Book? findById(String id) {
    final clean = id.trim();
    for (final b in books) {
      if (b.id == clean) return b;
    }
    final numId = int.tryParse(clean);
    final distinct = uniqueBooks;
    if (numId != null && numId >= 1 && numId <= distinct.length) {
      return distinct[numId - 1];
    }
    return null;
  }

  /// Queries curated mock books using optional category, search, persona,
  /// listing type, price range, and sort filters.
  static List<Book> queryBooks({
    String? category,
    String? searchQuery,
    String? sortBy,
    String? listingType,
    double? minPrice,
    double? maxPrice,
    String? persona,
    bool exploreAll = false,
  }) {
    Iterable<Book> result = uniqueBooks;

    if (!exploreAll &&
        persona != null &&
        persona.trim().toLowerCase() == 'student') {
      final academic = result.where((b) {
        final cats = [
          b.category,
          ...b.categories,
        ].map((e) => e.toLowerCase()).toList();
        return cats.any(
              (c) =>
                  c.contains('textbook') ||
                  c.contains('academic') ||
                  c.contains('technology') ||
                  c.contains('philosophy') ||
                  c.contains('non-fiction'),
            ) ||
            b.title.toLowerCase().contains('calculus');
      }).toList();
      if (academic.isNotEmpty) {
        result = academic;
      }
    }

    if (category != null &&
        category.trim().isNotEmpty &&
        category.trim().toLowerCase() != 'all' &&
        category.trim().toLowerCase() != 'all books' &&
        category.trim().toLowerCase() != 'all academic') {
      final catLower = category.trim().toLowerCase();
      result = result.where(
        (b) =>
            b.category.toLowerCase().contains(catLower) ||
            b.categories.any((c) => c.toLowerCase().contains(catLower)),
      );
    }

    if (listingType != null &&
        listingType.trim().isNotEmpty &&
        listingType != 'All') {
      result = result.where((b) => b.listingType.name == listingType);
    }

    if (minPrice != null) {
      result = result.where((b) => b.price >= minPrice);
    }
    if (maxPrice != null) {
      result = result.where((b) => b.price <= maxPrice);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      result = result.where(
        (b) =>
            b.title.toLowerCase().contains(q) ||
            b.author.toLowerCase().contains(q) ||
            b.category.toLowerCase().contains(q) ||
            b.categories.any((c) => c.toLowerCase().contains(q)) ||
            b.description.toLowerCase().contains(q),
      );
    }

    final list = result.toList();
    if (sortBy == 'price_asc') {
      list.sort((a, b) => a.price.compareTo(b.price));
    } else if (sortBy == 'price_desc') {
      list.sort((a, b) => b.price.compareTo(a.price));
    } else if (sortBy == 'rating') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  /// Maps a [Book] entity to the API map structure expected by BrowseBooksPage.
  static Map<String, dynamic> toApiJson(Book b) {
    return {
      'id': b.id,
      'title': b.title,
      'author': b.author,
      'price': b.price,
      'cover_url': b.coverUrl,
      'image_url': b.coverUrl,
      'category': b.category,
      'rating': b.rating,
      'listing_type': b.listingType.name,
      'edition': b.edition,
      'pages': b.pages,
      'condition': 'Very Good',
      'condition_verification': b.conditionVerification,
      'description': b.description,
      'publisher': b.publisher,
      'language': b.language,
      'totalReviews': b.totalReviews,
      'is_verified': true,
    };
  }
}
