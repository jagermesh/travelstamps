import Foundation

// Verbatim copies of the owner's catalog package of 2026-12-23 (support/rps-v2/full-20261222/deliver/catalog-final-20261223/):
// deltas.json, impact.json (only id / action / current / proposed per card) and visibility.csv. Embedded so the tests do not
// depend on the delivery folder. Test data, never loaded by the app.
enum CatalogFinal20261223Data {
    static let deltasJSON = #"""
[
  {
    "id": "wd:Q185672",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "city",
        "proposed_present": true,
        "proposed": "historic_town"
      },
      "interests": {
        "before_present": true,
        "before": [
          "regionalCities"
        ],
        "proposed_present": false,
        "proposed": null
      }
    }
  },
  {
    "id": "wd:Q207680",
    "action": "change",
    "delta": {
      "countryCodes": {
        "before_present": true,
        "before": [
          "RU"
        ],
        "proposed_present": true,
        "proposed": [
          "GE"
        ]
      },
      "region": {
        "before_present": true,
        "before": "North Ossetia–Alania",
        "proposed_present": true,
        "proposed": "Mtskheta-Mtianeti"
      },
      "regions": {
        "before_present": true,
        "before": [
          "North Ossetia–Alania",
          "Mtskheta-Mtianeti"
        ],
        "proposed_present": true,
        "proposed": [
          "Mtskheta-Mtianeti"
        ]
      }
    }
  },
  {
    "id": "wd:Q216993",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "city",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "interests": {
        "before_present": true,
        "before": [
          "regionalCities"
        ],
        "proposed_present": false,
        "proposed": null
      }
    }
  },
  {
    "id": "wd:Q527809",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "city",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "interests": {
        "before_present": true,
        "before": [
          "regionalCities"
        ],
        "proposed_present": false,
        "proposed": null
      }
    }
  },
  {
    "id": "wd:Q654866",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "national",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "national_park",
        "proposed_present": true,
        "proposed": "temple"
      }
    }
  },
  {
    "id": "wd:Q658437",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "city",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "interests": {
        "before_present": true,
        "before": [
          "regionalCities"
        ],
        "proposed_present": false,
        "proposed": null
      }
    }
  },
  {
    "id": "wd:Q753162",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "cathedral",
        "proposed_present": true,
        "proposed": "world_heritage"
      }
    }
  },
  {
    "id": "wd:Q1340624",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "archaeological_site",
        "proposed_present": true,
        "proposed": "mountain"
      },
      "biome": {
        "before_present": true,
        "before": "historic",
        "proposed_present": true,
        "proposed": "volcano"
      },
      "interests": {
        "before_present": false,
        "before": null,
        "proposed_present": true,
        "proposed": [
          "mountains"
        ]
      }
    }
  },
  {
    "id": "wd:Q1430185",
    "action": "keep",
    "delta": {}
  },
  {
    "id": "wd:Q1516096",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "ski_resort",
        "proposed_present": true,
        "proposed": "mountain"
      },
      "interests": {
        "before_present": true,
        "before": [
          "skiResorts"
        ],
        "proposed_present": true,
        "proposed": [
          "mountains"
        ]
      }
    }
  },
  {
    "id": "wd:Q1626072",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "protected",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "national_monument",
        "proposed_present": true,
        "proposed": "historical_park"
      }
    }
  },
  {
    "id": "wd:Q3545006",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "dive_site",
        "proposed_present": true,
        "proposed": "museum"
      },
      "biome": {
        "before_present": true,
        "before": "coast",
        "proposed_present": true,
        "proposed": "historic"
      },
      "interests": {
        "before_present": false,
        "before": null,
        "proposed_present": true,
        "proposed": [
          "museums"
        ]
      }
    }
  },
  {
    "id": "wd:Q5027451",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "protected",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "national_monument",
        "proposed_present": true,
        "proposed": "historical_monument"
      }
    }
  },
  {
    "id": "wd:Q6978237",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "protected",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "nature_reserve",
        "proposed_present": true,
        "proposed": "museum"
      },
      "biome": {
        "before_present": true,
        "before": "forest",
        "proposed_present": true,
        "proposed": "historic"
      },
      "interests": {
        "before_present": false,
        "before": null,
        "proposed_present": true,
        "proposed": [
          "museums"
        ]
      }
    }
  },
  {
    "id": "wd:Q7458146",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "protected",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "national_monument",
        "proposed_present": true,
        "proposed": "historical_monument"
      }
    }
  },
  {
    "id": "wd:Q7590832",
    "action": "change",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "historic_town",
        "proposed_present": true,
        "proposed": "castle"
      }
    }
  },
  {
    "id": "wd:Q29641897",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "protected",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "national_monument",
        "proposed_present": true,
        "proposed": "historical_monument"
      }
    }
  },
  {
    "id": "wd:Q42171362",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "national",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "national_park",
        "proposed_present": true,
        "proposed": "archaeological_site"
      }
    }
  },
  {
    "id": "wd:Q73122275",
    "action": "change",
    "delta": {
      "kind": {
        "before_present": true,
        "before": "protected",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "subtype": {
        "before_present": true,
        "before": "national_monument",
        "proposed_present": true,
        "proposed": "historical_monument"
      }
    }
  }
]
"""#

    static let impactJSON = #"""
[
 {
  "id": "wd:Q185672",
  "action": "change",
  "current": {
   "id": "wd:Q185672",
   "name": "Grytviken",
   "countryCodes": [
    "AR",
    "GB"
   ],
   "latitude": -54.2815,
   "longitude": -36.508,
   "kind": "landmark",
   "subtype": "city",
   "biome": "city",
   "interests": [
    "regionalCities"
   ],
   "feat": false,
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q185672",
   "name": "Grytviken",
   "countryCodes": [
    "AR",
    "GB"
   ],
   "latitude": -54.2815,
   "longitude": -36.508,
   "kind": "landmark",
   "subtype": "historic_town",
   "biome": "city",
   "feat": false,
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q207680",
  "action": "change",
  "current": {
   "id": "wd:Q207680",
   "name": "Mount Kazbek",
   "countryCodes": [
    "RU"
   ],
   "region": "North Ossetia–Alania",
   "regions": [
    "North Ossetia–Alania",
    "Mtskheta-Mtianeti"
   ],
   "latitude": 42.6969,
   "longitude": 44.5189,
   "kind": "landmark",
   "subtype": "mountain",
   "biome": "mountain",
   "interests": [
    "mountains"
   ],
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q207680",
   "name": "Mount Kazbek",
   "countryCodes": [
    "GE"
   ],
   "region": "Mtskheta-Mtianeti",
   "regions": [
    "Mtskheta-Mtianeti"
   ],
   "latitude": 42.6969,
   "longitude": 44.5189,
   "kind": "landmark",
   "subtype": "mountain",
   "biome": "mountain",
   "interests": [
    "mountains"
   ],
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q216993",
  "action": "change",
  "current": {
   "id": "wd:Q216993",
   "name": "Ios",
   "countryCodes": [
    "GR"
   ],
   "region": "Decentralized Administration of the Aegean",
   "latitude": 36.7167,
   "longitude": 25.3167,
   "kind": "landmark",
   "subtype": "city",
   "biome": "coast",
   "interests": [
    "regionalCities"
   ],
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q216993",
   "name": "Ios",
   "countryCodes": [
    "GR"
   ],
   "region": "Decentralized Administration of the Aegean",
   "latitude": 36.7167,
   "longitude": 25.3167,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "coast",
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q527809",
  "action": "change",
  "current": {
   "id": "wd:Q527809",
   "name": "Kalymnos",
   "countryCodes": [
    "GR"
   ],
   "region": "Decentralized Administration of the Aegean",
   "latitude": 36.9959,
   "longitude": 26.995,
   "kind": "landmark",
   "subtype": "city",
   "biome": "coast",
   "interests": [
    "regionalCities"
   ],
   "feat": false,
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q527809",
   "name": "Kalymnos",
   "countryCodes": [
    "GR"
   ],
   "region": "Decentralized Administration of the Aegean",
   "latitude": 36.9959,
   "longitude": 26.995,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "coast",
   "feat": false,
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q654866",
  "action": "change",
  "current": {
   "id": "wd:Q654866",
   "name": "Saint Peter Church, Capernaum",
   "countryCodes": [
    "IL"
   ],
   "region": "Northern District",
   "latitude": 32.8806,
   "longitude": 35.5754,
   "kind": "national",
   "subtype": "national_park",
   "biome": "historic",
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q654866",
   "name": "Saint Peter Church, Capernaum",
   "countryCodes": [
    "IL"
   ],
   "region": "Northern District",
   "latitude": 32.8806,
   "longitude": 35.5754,
   "kind": "landmark",
   "subtype": "temple",
   "biome": "historic",
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q658437",
  "action": "change",
  "current": {
   "id": "wd:Q658437",
   "name": "Imbros",
   "countryCodes": [
    "TR"
   ],
   "region": "Çanakkale Province",
   "latitude": 40.2331,
   "longitude": 25.903,
   "kind": "landmark",
   "subtype": "city",
   "biome": "coast",
   "interests": [
    "regionalCities"
   ],
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q658437",
   "name": "Imbros",
   "countryCodes": [
    "TR"
   ],
   "region": "Çanakkale Province",
   "latitude": 40.2331,
   "longitude": 25.903,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "coast",
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q753162",
  "action": "change",
  "current": {
   "id": "wd:Q753162",
   "name": "Sacri Monti of Piedmont and Lombardy",
   "countryCodes": [
    "IT"
   ],
   "region": "Lombardy",
   "regions": [
    "Lombardy",
    "Piedmont"
   ],
   "latitude": 45.9746,
   "longitude": 9.1696,
   "kind": "landmark",
   "subtype": "cathedral",
   "biome": "monument",
   "interests": [
    "unesco"
   ],
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q753162",
   "name": "Sacri Monti of Piedmont and Lombardy",
   "countryCodes": [
    "IT"
   ],
   "region": "Lombardy",
   "regions": [
    "Lombardy",
    "Piedmont"
   ],
   "latitude": 45.9746,
   "longitude": 9.1696,
   "kind": "landmark",
   "subtype": "world_heritage",
   "biome": "monument",
   "interests": [
    "unesco"
   ],
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q1340624",
  "action": "change",
  "current": {
   "id": "wd:Q1340624",
   "name": "Rano Kau",
   "countryCodes": [
    "CL"
   ],
   "region": "Valparaíso Region",
   "city": "Isla de Pascua",
   "latitude": -27.1864,
   "longitude": -109.4353,
   "kind": "landmark",
   "subtype": "archaeological_site",
   "biome": "historic",
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q1340624",
   "name": "Rano Kau",
   "countryCodes": [
    "CL"
   ],
   "region": "Valparaíso Region",
   "city": "Isla de Pascua",
   "latitude": -27.1864,
   "longitude": -109.4353,
   "kind": "landmark",
   "subtype": "mountain",
   "biome": "volcano",
   "feat": false,
   "ai_featured": true,
   "interests": [
    "mountains"
   ]
  }
 },
 {
  "id": "wd:Q1430185",
  "action": "keep",
  "current": {
   "id": "wd:Q1430185",
   "name": "Rockefeller Museum",
   "countryCodes": [
    "IL",
    "PS"
   ],
   "region": "West Bank",
   "regions": [
    "West Bank",
    "Jerusalem District"
   ],
   "regionCountries": {
    "Jerusalem District": "IL"
   },
   "city": "Jerusalem",
   "latitude": 31.7844,
   "longitude": 35.2358,
   "kind": "landmark",
   "subtype": "museum",
   "biome": "city",
   "interests": [
    "museums"
   ],
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q1430185",
   "name": "Rockefeller Museum",
   "countryCodes": [
    "IL",
    "PS"
   ],
   "region": "West Bank",
   "regions": [
    "West Bank",
    "Jerusalem District"
   ],
   "regionCountries": {
    "Jerusalem District": "IL"
   },
   "city": "Jerusalem",
   "latitude": 31.7844,
   "longitude": 35.2358,
   "kind": "landmark",
   "subtype": "museum",
   "biome": "city",
   "interests": [
    "museums"
   ],
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q1516096",
  "action": "change",
  "current": {
   "id": "wd:Q1516096",
   "name": "Tochal",
   "countryCodes": [
    "IR"
   ],
   "region": "Tehran Province",
   "latitude": 35.8842,
   "longitude": 51.4197,
   "kind": "landmark",
   "subtype": "ski_resort",
   "biome": "mountain",
   "interests": [
    "skiResorts"
   ],
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q1516096",
   "name": "Tochal",
   "countryCodes": [
    "IR"
   ],
   "region": "Tehran Province",
   "latitude": 35.8842,
   "longitude": 51.4197,
   "kind": "landmark",
   "subtype": "mountain",
   "biome": "mountain",
   "interests": [
    "mountains"
   ],
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q1626072",
  "action": "change",
  "current": {
   "id": "wd:Q1626072",
   "name": "Homestead National Historical Park",
   "countryCodes": [
    "US"
   ],
   "region": "Nebraska",
   "latitude": 40.2853,
   "longitude": -96.8219,
   "kind": "protected",
   "subtype": "national_monument",
   "biome": "historic",
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q1626072",
   "name": "Homestead National Historical Park",
   "countryCodes": [
    "US"
   ],
   "region": "Nebraska",
   "latitude": 40.2853,
   "longitude": -96.8219,
   "kind": "landmark",
   "subtype": "historical_park",
   "biome": "historic",
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q3545006",
  "action": "change",
  "current": {
   "id": "wd:Q3545006",
   "name": "USS Cairo",
   "countryCodes": [
    "US"
   ],
   "region": "Mississippi",
   "latitude": 32.3758,
   "longitude": -90.8667,
   "kind": "landmark",
   "subtype": "dive_site",
   "biome": "coast",
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q3545006",
   "name": "USS Cairo",
   "countryCodes": [
    "US"
   ],
   "region": "Mississippi",
   "latitude": 32.3758,
   "longitude": -90.8667,
   "kind": "landmark",
   "subtype": "museum",
   "biome": "historic",
   "ai_featured": false,
   "interests": [
    "museums"
   ]
  }
 },
 {
  "id": "wd:Q5027451",
  "action": "change",
  "current": {
   "id": "wd:Q5027451",
   "name": "Camp Nelson National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "Kentucky",
   "latitude": 37.7878,
   "longitude": -84.5981,
   "kind": "protected",
   "subtype": "national_monument",
   "biome": "forest",
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q5027451",
   "name": "Camp Nelson National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "Kentucky",
   "latitude": 37.7878,
   "longitude": -84.5981,
   "kind": "landmark",
   "subtype": "historical_monument",
   "biome": "forest",
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q6978237",
  "action": "change",
  "current": {
   "id": "wd:Q6978237",
   "name": "National Reserve \"Sophia of Kyiv\"",
   "countryCodes": [
    "UA"
   ],
   "region": "Kyiv",
   "latitude": 50.45,
   "longitude": 30.5167,
   "kind": "protected",
   "subtype": "nature_reserve",
   "biome": "forest",
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q6978237",
   "name": "National Reserve \"Sophia of Kyiv\"",
   "countryCodes": [
    "UA"
   ],
   "region": "Kyiv",
   "latitude": 50.45,
   "longitude": 30.5167,
   "kind": "landmark",
   "subtype": "museum",
   "biome": "historic",
   "feat": false,
   "ai_featured": true,
   "interests": [
    "museums"
   ]
  }
 },
 {
  "id": "wd:Q7458146",
  "action": "change",
  "current": {
   "id": "wd:Q7458146",
   "name": "Belmont–Paul Women's Equality National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "District of Columbia",
   "latitude": 38.8922,
   "longitude": -77.0036,
   "kind": "protected",
   "subtype": "national_monument",
   "biome": "forest",
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q7458146",
   "name": "Belmont–Paul Women's Equality National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "District of Columbia",
   "latitude": 38.8922,
   "longitude": -77.0036,
   "kind": "landmark",
   "subtype": "historical_monument",
   "biome": "forest",
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q7590832",
  "action": "change",
  "current": {
   "id": "wd:Q7590832",
   "name": "St. Nicholas Fortress",
   "countryCodes": [
    "HR"
   ],
   "region": "Adriatic Croatia",
   "city": "Šibenik",
   "latitude": 43.7216,
   "longitude": 15.8545,
   "kind": "landmark",
   "subtype": "historic_town",
   "biome": "historic",
   "interests": [
    "unesco"
   ],
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q7590832",
   "name": "St. Nicholas Fortress",
   "countryCodes": [
    "HR"
   ],
   "region": "Adriatic Croatia",
   "city": "Šibenik",
   "latitude": 43.7216,
   "longitude": 15.8545,
   "kind": "landmark",
   "subtype": "castle",
   "biome": "historic",
   "interests": [
    "unesco"
   ],
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q29641897",
  "action": "change",
  "current": {
   "id": "wd:Q29641897",
   "name": "Medgar and Myrlie Evers Home National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "Mississippi",
   "city": "Jackson",
   "latitude": 32.3408,
   "longitude": -90.2125,
   "kind": "protected",
   "subtype": "national_monument",
   "biome": "forest",
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q29641897",
   "name": "Medgar and Myrlie Evers Home National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "Mississippi",
   "city": "Jackson",
   "latitude": 32.3408,
   "longitude": -90.2125,
   "kind": "landmark",
   "subtype": "historical_monument",
   "biome": "forest",
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q42171362",
  "action": "change",
  "current": {
   "id": "wd:Q42171362",
   "name": "Gallipoli Peninsula Historic Site",
   "countryCodes": [
    "TR"
   ],
   "region": "Çanakkale Province",
   "latitude": 40.1703,
   "longitude": 26.3677,
   "kind": "national",
   "subtype": "national_park",
   "biome": "historic",
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q42171362",
   "name": "Gallipoli Peninsula Historic Site",
   "countryCodes": [
    "TR"
   ],
   "region": "Çanakkale Province",
   "latitude": 40.1703,
   "longitude": 26.3677,
   "kind": "landmark",
   "subtype": "archaeological_site",
   "biome": "historic",
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q73122275",
  "action": "change",
  "current": {
   "id": "wd:Q73122275",
   "name": "Fort McHenry National Monument and Historic Shrine",
   "countryCodes": [
    "US"
   ],
   "region": "Maryland",
   "city": "Baltimore",
   "latitude": 39.2631,
   "longitude": -76.5797,
   "kind": "protected",
   "subtype": "national_monument",
   "biome": "historic",
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q73122275",
   "name": "Fort McHenry National Monument and Historic Shrine",
   "countryCodes": [
    "US"
   ],
   "region": "Maryland",
   "city": "Baltimore",
   "latitude": 39.2631,
   "longitude": -76.5797,
   "kind": "landmark",
   "subtype": "historical_monument",
   "biome": "historic",
   "ai_featured": true
  }
 }
]
"""#

    static let visibilityCSV = #"""
id,name,stage,scenario,isFeatured,isCountryOnly,umbrella,groups_all,groups_no_interests,global_all,global_no_interests,home_all,home_no_interests
wd:Q185672,Grytviken,before,full_category,False,False,False,regionalCities,,True,False,AR | GB,
wd:Q185672,Grytviken,before,featured_or_interest,False,False,False,regionalCities,,True,False,AR | GB,
wd:Q185672,Grytviken,proposed,full_category,False,False,False,historicSites,historicSites,True,True,AR | GB,AR | GB
wd:Q185672,Grytviken,proposed,featured_or_interest,False,False,False,,,False,False,,
wd:Q207680,Mount Kazbek,before,full_category,True,True,False,landmarks | mountains,landmarks,False,False,RU,RU
wd:Q207680,Mount Kazbek,before,featured_or_interest,True,True,False,landmarks | mountains,landmarks,False,False,RU,RU
wd:Q207680,Mount Kazbek,proposed,full_category,True,False,False,landmarks | mountains,landmarks,True,True,GE,GE
wd:Q207680,Mount Kazbek,proposed,featured_or_interest,True,False,False,landmarks | mountains,landmarks,True,True,GE,GE
wd:Q216993,Ios,before,full_category,True,False,False,regionalCities,,True,False,GR,
wd:Q216993,Ios,before,featured_or_interest,True,False,False,regionalCities,,True,False,GR,
wd:Q216993,Ios,proposed,full_category,True,False,False,landmarks,landmarks,True,True,GR,GR
wd:Q216993,Ios,proposed,featured_or_interest,True,False,False,landmarks,landmarks,True,True,GR,GR
wd:Q527809,Kalymnos,before,full_category,False,False,False,regionalCities,,True,False,GR,
wd:Q527809,Kalymnos,before,featured_or_interest,False,False,False,regionalCities,,True,False,GR,
wd:Q527809,Kalymnos,proposed,full_category,False,False,False,landmarks,landmarks,True,True,GR,GR
wd:Q527809,Kalymnos,proposed,featured_or_interest,False,False,False,,,False,False,,
wd:Q654866,"Saint Peter Church, Capernaum",before,full_category,True,False,False,nationalParks,nationalParks,True,True,IL,IL
wd:Q654866,"Saint Peter Church, Capernaum",before,featured_or_interest,True,False,False,nationalParks,nationalParks,True,True,IL,IL
wd:Q654866,"Saint Peter Church, Capernaum",proposed,full_category,True,False,False,historicSites,historicSites,True,True,IL,IL
wd:Q654866,"Saint Peter Church, Capernaum",proposed,featured_or_interest,True,False,False,historicSites,historicSites,True,True,IL,IL
wd:Q658437,Imbros,before,full_category,False,False,False,regionalCities,,True,False,TR,
wd:Q658437,Imbros,before,featured_or_interest,False,False,False,regionalCities,,True,False,TR,
wd:Q658437,Imbros,proposed,full_category,False,False,False,landmarks,landmarks,True,True,TR,TR
wd:Q658437,Imbros,proposed,featured_or_interest,False,False,False,,,False,False,,
wd:Q753162,Sacri Monti of Piedmont and Lombardy,before,full_category,True,False,False,historicSites | unesco,historicSites,True,True,IT,IT
wd:Q753162,Sacri Monti of Piedmont and Lombardy,before,featured_or_interest,True,False,False,historicSites | unesco,historicSites,True,True,IT,IT
wd:Q753162,Sacri Monti of Piedmont and Lombardy,proposed,full_category,True,False,False,landmarks | unesco,landmarks,True,True,IT,IT
wd:Q753162,Sacri Monti of Piedmont and Lombardy,proposed,featured_or_interest,True,False,False,landmarks | unesco,landmarks,True,True,IT,IT
wd:Q1340624,Rano Kau,before,full_category,True,False,False,historicSites,historicSites,True,True,CL,CL
wd:Q1340624,Rano Kau,before,featured_or_interest,True,False,False,historicSites,historicSites,True,True,CL,CL
wd:Q1340624,Rano Kau,proposed,full_category,True,False,False,landmarks | mountains,landmarks,True,True,CL,CL
wd:Q1340624,Rano Kau,proposed,featured_or_interest,True,False,False,landmarks | mountains,landmarks,True,True,CL,CL
wd:Q1430185,Rockefeller Museum,before,full_category,True,False,False,landmarks | museums,landmarks,True,True,IL | PS,IL | PS
wd:Q1430185,Rockefeller Museum,before,featured_or_interest,True,False,False,landmarks | museums,landmarks,True,True,IL | PS,IL | PS
wd:Q1430185,Rockefeller Museum,proposed,full_category,True,False,False,landmarks | museums,landmarks,True,True,IL | PS,IL | PS
wd:Q1430185,Rockefeller Museum,proposed,featured_or_interest,True,False,False,landmarks | museums,landmarks,True,True,IL | PS,IL | PS
wd:Q1516096,Tochal,before,full_category,True,False,False,landmarks | skiResorts,landmarks,True,True,IR,IR
wd:Q1516096,Tochal,before,featured_or_interest,True,False,False,landmarks | skiResorts,landmarks,True,True,IR,IR
wd:Q1516096,Tochal,proposed,full_category,True,False,False,landmarks | mountains,landmarks,True,True,IR,IR
wd:Q1516096,Tochal,proposed,featured_or_interest,True,False,False,landmarks | mountains,landmarks,True,True,IR,IR
wd:Q1626072,Homestead National Historical Park,before,full_category,False,False,False,natureReserves,natureReserves,True,True,US,US
wd:Q1626072,Homestead National Historical Park,before,featured_or_interest,False,False,False,,,False,False,,
wd:Q1626072,Homestead National Historical Park,proposed,full_category,False,False,False,historicSites,historicSites,True,True,US,US
wd:Q1626072,Homestead National Historical Park,proposed,featured_or_interest,False,False,False,,,False,False,,
wd:Q3545006,USS Cairo,before,full_category,False,False,False,landmarks,landmarks,True,True,US,US
wd:Q3545006,USS Cairo,before,featured_or_interest,False,False,False,,,False,False,,
wd:Q3545006,USS Cairo,proposed,full_category,False,False,False,landmarks | museums,landmarks,True,True,US,US
wd:Q3545006,USS Cairo,proposed,featured_or_interest,False,False,False,museums,,True,False,US,
wd:Q5027451,Camp Nelson National Monument,before,full_category,False,False,False,natureReserves,natureReserves,True,True,US,US
wd:Q5027451,Camp Nelson National Monument,before,featured_or_interest,False,False,False,,,False,False,,
wd:Q5027451,Camp Nelson National Monument,proposed,full_category,False,False,False,historicSites,historicSites,True,True,US,US
wd:Q5027451,Camp Nelson National Monument,proposed,featured_or_interest,False,False,False,,,False,False,,
wd:Q6978237,"National Reserve ""Sophia of Kyiv""",before,full_category,True,False,False,natureReserves,natureReserves,True,True,UA,UA
wd:Q6978237,"National Reserve ""Sophia of Kyiv""",before,featured_or_interest,True,False,False,natureReserves,natureReserves,True,True,UA,UA
wd:Q6978237,"National Reserve ""Sophia of Kyiv""",proposed,full_category,True,False,False,landmarks | museums,landmarks,True,True,UA,UA
wd:Q6978237,"National Reserve ""Sophia of Kyiv""",proposed,featured_or_interest,True,False,False,landmarks | museums,landmarks,True,True,UA,UA
wd:Q7458146,Belmont–Paul Women's Equality National Monument,before,full_category,False,False,False,natureReserves,natureReserves,True,True,US,US
wd:Q7458146,Belmont–Paul Women's Equality National Monument,before,featured_or_interest,False,False,False,,,False,False,,
wd:Q7458146,Belmont–Paul Women's Equality National Monument,proposed,full_category,False,False,False,historicSites,historicSites,True,True,US,US
wd:Q7458146,Belmont–Paul Women's Equality National Monument,proposed,featured_or_interest,False,False,False,,,False,False,,
wd:Q7590832,St. Nicholas Fortress,before,full_category,True,False,False,historicSites | unesco,historicSites,True,True,HR,HR
wd:Q7590832,St. Nicholas Fortress,before,featured_or_interest,True,False,False,historicSites | unesco,historicSites,True,True,HR,HR
wd:Q7590832,St. Nicholas Fortress,proposed,full_category,True,False,False,historicSites | unesco,historicSites,True,True,HR,HR
wd:Q7590832,St. Nicholas Fortress,proposed,featured_or_interest,True,False,False,historicSites | unesco,historicSites,True,True,HR,HR
wd:Q29641897,Medgar and Myrlie Evers Home National Monument,before,full_category,True,False,False,natureReserves,natureReserves,True,True,US,US
wd:Q29641897,Medgar and Myrlie Evers Home National Monument,before,featured_or_interest,True,False,False,natureReserves,natureReserves,True,True,US,US
wd:Q29641897,Medgar and Myrlie Evers Home National Monument,proposed,full_category,True,False,False,historicSites,historicSites,True,True,US,US
wd:Q29641897,Medgar and Myrlie Evers Home National Monument,proposed,featured_or_interest,True,False,False,historicSites,historicSites,True,True,US,US
wd:Q42171362,Gallipoli Peninsula Historic Site,before,full_category,True,False,False,nationalParks,nationalParks,True,True,TR,TR
wd:Q42171362,Gallipoli Peninsula Historic Site,before,featured_or_interest,True,False,False,nationalParks,nationalParks,True,True,TR,TR
wd:Q42171362,Gallipoli Peninsula Historic Site,proposed,full_category,True,False,False,historicSites,historicSites,True,True,TR,TR
wd:Q42171362,Gallipoli Peninsula Historic Site,proposed,featured_or_interest,True,False,False,historicSites,historicSites,True,True,TR,TR
wd:Q73122275,Fort McHenry National Monument and Historic Shrine,before,full_category,True,False,False,natureReserves,natureReserves,True,True,US,US
wd:Q73122275,Fort McHenry National Monument and Historic Shrine,before,featured_or_interest,True,False,False,natureReserves,natureReserves,True,True,US,US
wd:Q73122275,Fort McHenry National Monument and Historic Shrine,proposed,full_category,True,False,False,historicSites,historicSites,True,True,US,US
wd:Q73122275,Fort McHenry National Monument and Historic Shrine,proposed,featured_or_interest,True,False,False,historicSites,historicSites,True,True,US,US
"""#
}
