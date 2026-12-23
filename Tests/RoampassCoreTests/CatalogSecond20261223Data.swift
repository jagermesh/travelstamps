import Foundation

// Verbatim copies of the owner's SECOND catalog package of 2026-12-23 (support/rps-v2/full-20261222/deliver/catalog-second-20261223/):
// deltas.json, impact.json (only id / gate / current / proposed per card) and visibility.csv. Test data, never loaded by the app.
enum CatalogSecond20261223Data {
    static let deltasJSON = #"""
[
  {
    "id": "wd:Q155246",
    "gate": "apply",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "waterfall",
        "proposed_present": true,
        "proposed": "landmark"
      },
      "interests": {
        "before_present": true,
        "before": [
          "waterfalls"
        ],
        "proposed_present": false,
        "proposed": null
      }
    }
  },
  {
    "id": "wd:Q700606",
    "gate": "apply",
    "delta": {
      "name": {
        "before_present": true,
        "before": "Museum of Sarajevo 1878–1918",
        "proposed_present": true,
        "proposed": "Museum of Sarajevo"
      }
    }
  },
  {
    "id": "wd:Q804144",
    "gate": "apply",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "landmark",
        "proposed_present": true,
        "proposed": "city"
      },
      "interests": {
        "before_present": false,
        "before": null,
        "proposed_present": true,
        "proposed": [
          "regionalCities"
        ]
      },
      "biome": {
        "before_present": true,
        "before": "monument",
        "proposed_present": true,
        "proposed": "city"
      }
    }
  },
  {
    "id": "wd:Q1360456",
    "gate": "apply",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "landmark",
        "proposed_present": true,
        "proposed": "archaeological_site"
      }
    }
  },
  {
    "id": "wd:Q1621383",
    "gate": "map_check",
    "delta": {
      "latitude": {
        "before_present": true,
        "before": 64.105,
        "proposed_present": true,
        "proposed": 64.116
      },
      "longitude": {
        "before_present": true,
        "before": -19.8369,
        "proposed_present": true,
        "proposed": -19.8497
      }
    }
  },
  {
    "id": "wd:Q5944942",
    "gate": "first_package",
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
      },
      "biome": {
        "before_present": true,
        "before": "lake",
        "proposed_present": true,
        "proposed": "historic"
      }
    }
  },
  {
    "id": "wd:Q225060",
    "gate": "apply",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "beach",
        "proposed_present": true,
        "proposed": "landmark"
      }
    }
  },
  {
    "id": "wd:Q393878",
    "gate": "preserve",
    "delta": {}
  },
  {
    "id": "wd:Q2895643",
    "gate": "apply",
    "delta": {
      "subtype": {
        "before_present": true,
        "before": "beach",
        "proposed_present": true,
        "proposed": "landmark"
      }
    }
  },
  {
    "id": "wd:Q7021532",
    "gate": "preserve",
    "delta": {}
  },
  {
    "id": "wd:Q12367079",
    "gate": "apply",
    "delta": {
      "retired": {
        "before_present": false,
        "before": null,
        "proposed_present": true,
        "proposed": true
      }
    }
  }
]
"""#

    static let impactJSON = #"""
[
 {
  "id": "wd:Q155246",
  "gate": "apply",
  "current": {
   "id": "wd:Q155246",
   "name": "Hierve el Agua",
   "countryCodes": [
    "MX"
   ],
   "region": "Oaxaca",
   "latitude": 16.8655,
   "longitude": -96.276,
   "kind": "landmark",
   "subtype": "waterfall",
   "biome": "canyon",
   "interests": [
    "waterfalls"
   ],
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q155246",
   "name": "Hierve el Agua",
   "countryCodes": [
    "MX"
   ],
   "region": "Oaxaca",
   "latitude": 16.8655,
   "longitude": -96.276,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "canyon",
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q700606",
  "gate": "apply",
  "current": {
   "id": "wd:Q700606",
   "name": "Museum of Sarajevo 1878–1918",
   "countryCodes": [
    "BA"
   ],
   "city": "Sarajevo",
   "region": "Federation of Bosnia and Herzegovina",
   "latitude": 43.8609,
   "longitude": 18.4276,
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
   "id": "wd:Q700606",
   "name": "Museum of Sarajevo",
   "countryCodes": [
    "BA"
   ],
   "city": "Sarajevo",
   "region": "Federation of Bosnia and Herzegovina",
   "latitude": 43.8609,
   "longitude": 18.4276,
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
  "id": "wd:Q804144",
  "gate": "apply",
  "current": {
   "id": "wd:Q804144",
   "name": "Boquete",
   "countryCodes": [
    "PA"
   ],
   "region": "Chiriquí Province",
   "latitude": 8.78,
   "longitude": -82.4328,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "monument",
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q804144",
   "name": "Boquete",
   "countryCodes": [
    "PA"
   ],
   "region": "Chiriquí Province",
   "latitude": 8.78,
   "longitude": -82.4328,
   "kind": "landmark",
   "subtype": "city",
   "biome": "city",
   "feat": false,
   "ai_featured": true,
   "interests": [
    "regionalCities"
   ]
  }
 },
 {
  "id": "wd:Q1360456",
  "gate": "apply",
  "current": {
   "id": "wd:Q1360456",
   "name": "Tambomachay",
   "countryCodes": [
    "PE"
   ],
   "city": "Cusco",
   "region": "Cusco Department",
   "latitude": -13.4808,
   "longitude": -71.9647,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "historic",
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q1360456",
   "name": "Tambomachay",
   "countryCodes": [
    "PE"
   ],
   "city": "Cusco",
   "region": "Cusco Department",
   "latitude": -13.4808,
   "longitude": -71.9647,
   "kind": "landmark",
   "subtype": "archaeological_site",
   "biome": "historic",
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q1621383",
  "gate": "map_check",
  "current": {
   "id": "wd:Q1621383",
   "name": "Hjálparfoss",
   "countryCodes": [
    "IS"
   ],
   "region": "Southern Region",
   "regions": [
    "Southern Region",
    "Árnessýsla"
   ],
   "latitude": 64.105,
   "longitude": -19.8369,
   "kind": "landmark",
   "subtype": "waterfall",
   "biome": "canyon",
   "interests": [
    "waterfalls"
   ],
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q1621383",
   "name": "Hjálparfoss",
   "countryCodes": [
    "IS"
   ],
   "region": "Southern Region",
   "regions": [
    "Southern Region",
    "Árnessýsla"
   ],
   "latitude": 64.116,
   "longitude": -19.8497,
   "kind": "landmark",
   "subtype": "waterfall",
   "biome": "canyon",
   "interests": [
    "waterfalls"
   ],
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q5944942",
  "gate": "first_package",
  "current": {
   "id": "wd:Q5944942",
   "name": "Tule Lake National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "California",
   "latitude": 41.8894,
   "longitude": -121.3747,
   "kind": "protected",
   "subtype": "national_monument",
   "biome": "lake",
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q5944942",
   "name": "Tule Lake National Monument",
   "countryCodes": [
    "US"
   ],
   "region": "California",
   "latitude": 41.8894,
   "longitude": -121.3747,
   "kind": "landmark",
   "subtype": "historical_monument",
   "biome": "historic",
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q225060",
  "gate": "apply",
  "current": {
   "id": "wd:Q225060",
   "name": "Alter do Chão",
   "countryCodes": [
    "BR"
   ],
   "region": "Pará",
   "latitude": -2.5167,
   "longitude": -54.95,
   "kind": "landmark",
   "subtype": "beach",
   "biome": "coast",
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q225060",
   "name": "Alter do Chão",
   "countryCodes": [
    "BR"
   ],
   "region": "Pará",
   "latitude": -2.5167,
   "longitude": -54.95,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "coast",
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q393878",
  "gate": "preserve",
  "current": {
   "id": "wd:Q393878",
   "name": "King Edward Point",
   "countryCodes": [
    "GB"
   ],
   "latitude": -54.2823,
   "longitude": -36.4871,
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
   "id": "wd:Q393878",
   "name": "King Edward Point",
   "countryCodes": [
    "GB"
   ],
   "latitude": -54.2823,
   "longitude": -36.4871,
   "kind": "landmark",
   "subtype": "city",
   "biome": "city",
   "interests": [
    "regionalCities"
   ],
   "feat": false,
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q2895643",
  "gate": "apply",
  "current": {
   "id": "wd:Q2895643",
   "name": "Benagil",
   "countryCodes": [
    "PT"
   ],
   "latitude": 37.0875,
   "longitude": -8.4258,
   "kind": "landmark",
   "subtype": "beach",
   "biome": "coast",
   "feat": false,
   "ai_featured": true
  },
  "proposed": {
   "id": "wd:Q2895643",
   "name": "Benagil",
   "countryCodes": [
    "PT"
   ],
   "latitude": 37.0875,
   "longitude": -8.4258,
   "kind": "landmark",
   "subtype": "landmark",
   "biome": "coast",
   "feat": false,
   "ai_featured": true
  }
 },
 {
  "id": "wd:Q7021532",
  "gate": "preserve",
  "current": {
   "id": "wd:Q7021532",
   "name": "Nez Perce National Forest",
   "countryCodes": [
    "US"
   ],
   "region": "Idaho",
   "latitude": 45.45,
   "longitude": -115.918,
   "kind": "protected",
   "subtype": "national_forest",
   "biome": "forest",
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q7021532",
   "name": "Nez Perce National Forest",
   "countryCodes": [
    "US"
   ],
   "region": "Idaho",
   "latitude": 45.45,
   "longitude": -115.918,
   "kind": "protected",
   "subtype": "national_forest",
   "biome": "forest",
   "ai_featured": false
  }
 },
 {
  "id": "wd:Q12367079",
  "gate": "apply",
  "current": {
   "id": "wd:Q12367079",
   "name": "Stone Bridge",
   "countryCodes": [
    "EE"
   ],
   "region": "Tartu County",
   "latitude": 58.3808,
   "longitude": 26.7259,
   "kind": "landmark",
   "subtype": "bridge",
   "biome": "monument",
   "ai_featured": false
  },
  "proposed": {
   "id": "wd:Q12367079",
   "name": "Stone Bridge",
   "countryCodes": [
    "EE"
   ],
   "region": "Tartu County",
   "latitude": 58.3808,
   "longitude": 26.7259,
   "kind": "landmark",
   "subtype": "bridge",
   "biome": "monument",
   "ai_featured": false,
   "retired": true
  }
 }
]
"""#

    static let visibilityCSV = #"""
id,gate,stage,home,active,isFeatured,base,active_groups,full_all,full_no_interests,selection_all,selection_no_interests
wd:Q155246,apply,before,MX,true,true,"""landmarks""","[""landmarks"",""waterfalls""]","[""landmarks"",""waterfalls""]","[""landmarks""]","[""landmarks"",""waterfalls""]","[""landmarks""]"
wd:Q155246,apply,after_if_accepted,MX,true,true,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]"
wd:Q700606,apply,before,BA,true,true,"""landmarks""","[""landmarks"",""museums""]","[""landmarks"",""museums""]","[""landmarks""]","[""landmarks"",""museums""]","[""landmarks""]"
wd:Q700606,apply,after_if_accepted,BA,true,true,"""landmarks""","[""landmarks"",""museums""]","[""landmarks"",""museums""]","[""landmarks""]","[""landmarks"",""museums""]","[""landmarks""]"
wd:Q804144,apply,before,PA,true,true,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]"
wd:Q804144,apply,after_if_accepted,PA,true,true,null,"[""regionalCities""]","[""regionalCities""]",[],"[""regionalCities""]",[]
wd:Q1360456,apply,before,PE,true,true,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]"
wd:Q1360456,apply,after_if_accepted,PE,true,true,"""historicSites""","[""historicSites""]","[""historicSites""]","[""historicSites""]","[""historicSites""]","[""historicSites""]"
wd:Q1621383,map_check,before,IS,true,true,"""landmarks""","[""landmarks"",""waterfalls""]","[""landmarks"",""waterfalls""]","[""landmarks""]","[""landmarks"",""waterfalls""]","[""landmarks""]"
wd:Q1621383,map_check,after_if_accepted,IS,true,true,"""landmarks""","[""landmarks"",""waterfalls""]","[""landmarks"",""waterfalls""]","[""landmarks""]","[""landmarks"",""waterfalls""]","[""landmarks""]"
wd:Q5944942,first_package,before,US,true,false,"""natureReserves""","[""natureReserves""]","[""natureReserves""]","[""natureReserves""]",[],[]
wd:Q5944942,first_package,after_if_accepted,US,true,false,"""historicSites""","[""historicSites""]","[""historicSites""]","[""historicSites""]",[],[]
wd:Q225060,apply,before,BR,true,true,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]"
wd:Q225060,apply,after_if_accepted,BR,true,true,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]"
wd:Q393878,preserve,before,GB,true,false,null,"[""regionalCities""]","[""regionalCities""]",[],"[""regionalCities""]",[]
wd:Q393878,preserve,after_if_accepted,GB,true,false,null,"[""regionalCities""]","[""regionalCities""]",[],"[""regionalCities""]",[]
wd:Q2895643,apply,before,PT,true,true,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]"
wd:Q2895643,apply,after_if_accepted,PT,true,true,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]","[""landmarks""]"
wd:Q7021532,preserve,before,US,true,false,"""natureReserves""","[""natureReserves""]","[""natureReserves""]","[""natureReserves""]",[],[]
wd:Q7021532,preserve,after_if_accepted,US,true,false,"""natureReserves""","[""natureReserves""]","[""natureReserves""]","[""natureReserves""]",[],[]
wd:Q12367079,apply,before,EE,true,false,"""landmarks""","[""landmarks""]","[""landmarks""]","[""landmarks""]",[],[]
wd:Q12367079,apply,after_if_accepted,EE,false,false,"""landmarks""",[],[],[],[],[]
"""#
}
