// Model 2: Knowledge Graph (Neo4j + Cypher) - Amazon Rainforest Food Web
// Jalankan Bagian 1 + 2 sekaligus (idempotent via MERGE), lalu Bagian 3 satu per satu.

// Bagian 1: Constraint & Index

CREATE CONSTRAINT class_name_unique IF NOT EXISTS
FOR (c:Class) REQUIRE c.name IS UNIQUE;

CREATE CONSTRAINT individual_name_unique IF NOT EXISTS
FOR (i:Individual) REQUIRE i.name IS UNIQUE;

CREATE INDEX individual_zona IF NOT EXISTS
FOR (i:Individual) ON (i.zonaHabitat);

CREATE INDEX individual_pola_makan IF NOT EXISTS
FOR (i:Individual) ON (i.polaMakan);

SHOW CONSTRAINTS;

// Bagian 2: Data Class, Individual, dan Relationship

// 13 Class dengan hierarki IS_A; polaMakanDefault dipakai untuk uji default/exception (CQ5)
UNWIND [
  {id:'CLS01', name:'KomponenEkosistemAmazon', parent:null,                     level:1, tipe:'Primitive Class',
   deskripsi:'Kelas akar seluruh entitas dalam ekosistem Hutan Hujan Amazon.', polaMakanDefault:null},
  {id:'CLS02', name:'OrganismeBiotik',         parent:'KomponenEkosistemAmazon', level:2, tipe:'Primitive Class',
   deskripsi:'Seluruh makhluk hidup penyusun rantai dan jaring makanan Amazon.', polaMakanDefault:null},
  {id:'CLS03', name:'FaktorLingkungan',        parent:'KomponenEkosistemAmazon', level:2, tipe:'Primitive Class',
   deskripsi:'Faktor abiotik, jasa ekosistem, maupun ancaman ekologis.', polaMakanDefault:'NonBiotic'},
  {id:'CLS04', name:'ProdusenPrimer',          parent:'OrganismeBiotik',         level:3, tipe:'Primitive Class',
   deskripsi:'Organisme autotrof yang memproduksi energi melalui fotosintesis (Tingkat Trofik 1).', polaMakanDefault:'Autotroph'},
  {id:'CLS05', name:'Konsumen',                parent:'OrganismeBiotik',         level:3, tipe:'Primitive Class',
   deskripsi:'Organisme heterotrof yang memperoleh energi dengan memakan organisme lain.', polaMakanDefault:null},
  {id:'CLS06', name:'Pengurai',                parent:'OrganismeBiotik',         level:3, tipe:'Primitive Class',
   deskripsi:'Organisme detritivora dan dekomposer pengurai sisa materi organik.', polaMakanDefault:'Decomposer'},
  {id:'CLS07', name:'TumbuhanBerkayu',         parent:'ProdusenPrimer',          level:4, tipe:'Primitive Class',
   deskripsi:'Pohon kanopi dan semak penghasil buah, daun, serta penyimpan karbon.', polaMakanDefault:null},
  {id:'CLS08', name:'TumbuhanMerambatAlga',    parent:'ProdusenPrimer',          level:4, tipe:'Primitive Class',
   deskripsi:'Rotan, liana, dan alga perairan Amazon sebagai produsen dasar.', polaMakanDefault:null},
  {id:'CLS09', name:'KonsumenPrimer',          parent:'Konsumen',                level:4, tipe:'Primitive Class',
   deskripsi:'Herbivora pemakan produsen primer secara langsung (Tingkat Trofik 2).', polaMakanDefault:'Herbivore'},
  {id:'CLS10', name:'KonsumenSekunder',        parent:'Konsumen',                level:4, tipe:'Primitive Class',
   deskripsi:'Karnivora menengah dan omnivora yang memangsa konsumen primer (Tingkat Trofik 3).', polaMakanDefault:'Carnivore'},
  {id:'CLS11', name:'KonsumenTersier',         parent:'Konsumen',                level:4, tipe:'Primitive Class',
   deskripsi:'Predator puncak yang memangsa konsumen sekunder dan tidak memiliki pemangsa alami (Tingkat Trofik 4).', polaMakanDefault:'Carnivore'},
  {id:'CLS12', name:'PredatorPuncak',          parent:'KonsumenTersier',         level:5, tipe:'Defined Class (EquivalentTo)',
   deskripsi:'Defined Class OWL: Konsumen yang memangsa Konsumen lain DAN statusPredatorAlami = true. Di Neo4j keanggotaannya TIDAK disimpan, melainkan dihitung oleh query (CQ4).', polaMakanDefault:null},
  {id:'CLS13', name:'AncamanEkologis',         parent:'FaktorLingkungan',        level:3, tipe:'Primitive Class',
   deskripsi:'Gangguan lingkungan seperti deforestasi, kebakaran hutan, dan perubahan iklim.', polaMakanDefault:null}
] AS row
MERGE (c:Class {name: row.name})
SET c.classId          = row.id,
    c.level            = row.level,
    c.tipeClassOWL     = row.tipe,
    c.deskripsi        = row.deskripsi,
    c.polaMakanDefault = row.polaMakanDefault   // null -> properti dihapus
WITH c, row
WHERE row.parent IS NOT NULL
MERGE (p:Class {name: row.parent})
MERGE (c)-[:IS_A]->(p);

// 35 Individual; rentanKekeringanApi null sengaja tidak disimpan (CQ8)
UNWIND [
  {id:'IND01', name:'KapokTree',         kelas:'TumbuhanBerkayu',      trofik:1,  pola:'Autotroph',  zona:'Canopy',      predAlami:false, api:true,  ket:'Pohon raksasa kanopi Amazon (Ceiba pentandra)'},
  {id:'IND02', name:'BrazilNutTree',     kelas:'TumbuhanBerkayu',      trofik:1,  pola:'Autotroph',  zona:'Canopy',      predAlami:false, api:true,  ket:'Penghasil kacang Amazon, penopang ekosistem (WWF UK)'},
  {id:'IND03', name:'WildFigTree',       kelas:'TumbuhanBerkayu',      trofik:1,  pola:'Autotroph',  zona:'Canopy',      predAlami:false, api:null,  ket:'Pohon ara liar penghasil buah utama primata & burung (data api belum dicatat - CQ8)'},
  {id:'IND04', name:'CecropiaTree',      kelas:'TumbuhanBerkayu',      trofik:1,  pola:'Autotroph',  zona:'Canopy',      predAlami:false, api:true,  ket:'Pohon pakan utama kungkang (sloth)'},
  {id:'IND05', name:'AmazonShrub',       kelas:'TumbuhanBerkayu',      trofik:1,  pola:'Autotroph',  zona:'Understory',  predAlami:false, api:true,  ket:'Semak hutan hujan lapisan bawah (weebly.com)'},
  {id:'IND06', name:'Rattan',            kelas:'TumbuhanMerambatAlga', trofik:1,  pola:'Autotroph',  zona:'Understory',  predAlami:false, api:true,  ket:'Tumbuhan rotan merambat (weebly.com)'},
  {id:'IND07', name:'LianaVine',         kelas:'TumbuhanMerambatAlga', trofik:1,  pola:'Autotroph',  zona:'Canopy',      predAlami:false, api:null,  ket:'Tumbuhan merambat kanopi (data api belum dicatat - CQ8)'},
  {id:'IND08', name:'AmazonAlgae',       kelas:'TumbuhanMerambatAlga', trofik:1,  pola:'Autotroph',  zona:'Riverine',    predAlami:false, api:false, ket:'Alga perairan sungai Amazon (weebly.com)'},
  {id:'IND09', name:'ScarletMacaw',      kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'Canopy',      predAlami:false, api:true,  ket:'Burung makaw pemakan buah & biji (weebly.com)'},
  {id:'IND10', name:'TocoToucan',        kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'Canopy',      predAlami:false, api:true,  ket:'Burung tukan pemakan buah-buahan kanopi (weebly.com)'},
  {id:'IND11', name:'ThreeToedSloth',    kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'Canopy',      predAlami:false, api:true,  ket:'Kungkang pemakan daun pohon Cecropia (weebly.com)'},
  {id:'IND12', name:'BrazilianTapir',    kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'ForestFloor', predAlami:false, api:true,  ket:'Tapir pemakan daun, semak, dan tumbuhan air (weebly.com)'},
  {id:'IND13', name:'Capybara',          kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'Riverine',    predAlami:false, api:false, ket:'Hewan pengerat semi-akuatik pemakan rumput/alga'},
  {id:'IND14', name:'AmazonFruitBat',    kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'Canopy',      predAlami:false, api:null,  ket:'Kelelawar pemakan buah (data api belum dicatat - CQ8)'},
  {id:'IND15', name:'LeafcutterAnt',     kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'ForestFloor', predAlami:false, api:true,  ket:'Semut pemotong daun & pengurai materi tanaman (weebly.com)'},
  {id:'IND16', name:'AmazonGrasshopper', kelas:'KonsumenPrimer',       trofik:2,  pola:'Herbivore',  zona:'Understory',  predAlami:false, api:true,  ket:'Belalang pemakan dedaunan semak'},
  {id:'IND17', name:'SpiderMonkey',      kelas:'KonsumenPrimer',       trofik:2,  pola:'Omnivore',   zona:'Canopy',      predAlami:false, api:true,  ket:'EXCEPTION: Kelas KonsumenPrimer namun berpola makan Omnivore (buah + serangga)'},
  {id:'IND18', name:'GiantRiverOtter',   kelas:'KonsumenSekunder',     trofik:3,  pola:'Omnivore',   zona:'Riverine',    predAlami:false, api:false, ket:'EXCEPTION: Berang-berang sungai pemakan ikan/krustasea & tumbuhan air (weebly.com)'},
  {id:'IND19', name:'AmazonTreeFrog',    kelas:'KonsumenSekunder',     trofik:3,  pola:'Carnivore',  zona:'Understory',  predAlami:false, api:true,  ket:'Katak pohon pemakan serangga & belalang'},
  {id:'IND20', name:'PoisonDartFrog',    kelas:'KonsumenSekunder',     trofik:3,  pola:'Carnivore',  zona:'ForestFloor', predAlami:false, api:true,  ket:'Katak panah beracun pemakan semut & serangga kecil (weebly.com)'},
  {id:'IND21', name:'Piranha',           kelas:'KonsumenSekunder',     trofik:3,  pola:'Omnivore',   zona:'Riverine',    predAlami:false, api:false, ket:'EXCEPTION: Ikan sungai pemakan daging & biji/buah jatuh'},
  {id:'IND22', name:'EmeraldTreeBoa',    kelas:'KonsumenSekunder',     trofik:3,  pola:'Carnivore',  zona:'Canopy',      predAlami:false, api:true,  ket:'Ular pohon pemangsa kelelawar dan burung kecil'},
  {id:'IND23', name:'Ocelot',            kelas:'KonsumenSekunder',     trofik:3,  pola:'Carnivore',  zona:'ForestFloor', predAlami:false, api:true,  ket:'Kucing hutan menengah pemangsa pengerat & burung'},
  {id:'IND24', name:'Jaguar',            kelas:'KonsumenTersier',      trofik:4,  pola:'Carnivore',  zona:'ForestFloor', predAlami:true,  api:true,  ket:'Predator puncak Amazon memangsa tapir, kapibara, caiman (weebly.com)'},
  {id:'IND25', name:'Puma',              kelas:'KonsumenTersier',      trofik:4,  pola:'Carnivore',  zona:'ForestFloor', predAlami:true,  api:true,  ket:'Predator puncak memangsa rusa, tapir muda, monyet (weebly.com)'},
  {id:'IND26', name:'BoaConstrictor',    kelas:'KonsumenTersier',      trofik:4,  pola:'Carnivore',  zona:'Understory',  predAlami:true,  api:true,  ket:'Ular pembelit besar pemangsa monyet, burung, dan mamalia sedang (weebly.com)'},
  {id:'IND27', name:'BlackCaiman',       kelas:'KonsumenTersier',      trofik:4,  pola:'Carnivore',  zona:'Riverine',    predAlami:true,  api:false, ket:'Buaya puncak ekosistem sungai Amazon (weebly.com)'},
  {id:'IND28', name:'HarpyEagle',        kelas:'KonsumenTersier',      trofik:4,  pola:'Carnivore',  zona:'Canopy',      predAlami:true,  api:true,  ket:'Elang puncak pemangsa kungkang, makaw, dan monyet'},
  {id:'IND29', name:'GreenAnaconda',     kelas:'KonsumenTersier',      trofik:4,  pola:'Carnivore',  zona:'Riverine',    predAlami:true,  api:false, ket:'Predator puncak perairan memangsa kapibara dan berang-berang sungai'},
  {id:'IND30', name:'SaprotrophicFungi', kelas:'Pengurai',             trofik:0,  pola:'Decomposer', zona:'ForestFloor', predAlami:false, api:true,  ket:'Jamur pengurai kayu dan bangkai (weebly.com)'},
  {id:'IND31', name:'SoilBacteria',      kelas:'Pengurai',             trofik:0,  pola:'Decomposer', zona:'ForestFloor', predAlami:false, api:true,  ket:'Bakteri tanah pengurai nutrisi organik (weebly.com)'},
  {id:'IND32', name:'AmazonEarthworm',   kelas:'Pengurai',             trofik:0,  pola:'Decomposer', zona:'ForestFloor', predAlami:false, api:true,  ket:'Cacing tanah pengurai serasah (weebly.com)'},
  {id:'IND33', name:'RainforestTermite', kelas:'Pengurai',             trofik:0,  pola:'Decomposer', zona:'ForestFloor', predAlami:false, api:true,  ket:'Rayap pengurai kayu mati (weebly.com)'},
  {id:'IND34', name:'ForestFire2019',    kelas:'AncamanEkologis',      trofik:-1, pola:'NonBiotic',  zona:'Canopy',      predAlami:false, api:true,  ket:'Kebakaran hutan besar Amazon 2019 akibat kekeringan & deforestasi (Amazonaid.org)'},
  {id:'IND35', name:'Deforestation',     kelas:'AncamanEkologis',      trofik:-1, pola:'NonBiotic',  zona:'ForestFloor', predAlami:false, api:true,  ket:'Penggundulan hutan pemicu titik kritis ekosistem (Foodtank.com)'}
] AS row
MERGE (i:Individual {name: row.name})
SET i += {
      entityId:            row.id,
      tingkatTrofikAngka:  row.trofik,
      polaMakan:           row.pola,
      zonaHabitat:         row.zona,
      statusPredatorAlami: row.predAlami,
      rentanKekeringanApi: row.api,      // null -> properti tidak ada (CQ8)
      keterangan:          row.ket
    }
WITH i, row
MATCH (c:Class {name: row.kelas})
MERGE (i)-[:INSTANCE_OF]->(c);

// 54 Relasi domain

// MENGALIRKAN_ENERGI_KE (REL01-REL34, REL45-REL46)
UNWIND [
  ['REL01','WildFigTree','ScarletMacaw','Makaw memakan buah ara liar'],
  ['REL02','WildFigTree','SpiderMonkey','Monyet laba-laba memakan buah ara'],
  ['REL03','WildFigTree','TocoToucan','Tukan memakan buah ara'],
  ['REL04','BrazilNutTree','ScarletMacaw','Makaw memakan biji kacang Brazil'],
  ['REL05','CecropiaTree','ThreeToedSloth','Kungkang memakan daun Cecropia'],
  ['REL06','Rattan','BrazilianTapir','Tapir memakan tunas rotan'],
  ['REL07','AmazonShrub','BrazilianTapir','Tapir memakan semak hutan'],
  ['REL08','AmazonShrub','AmazonGrasshopper','Belalang memakan daun semak'],
  ['REL09','AmazonShrub','LeafcutterAnt','Semut pemotong daun memanen daun semak'],
  ['REL10','AmazonAlgae','Capybara','Kapibara memakan tumbuhan air & alga'],
  ['REL11','AmazonAlgae','GiantRiverOtter','Exception: Berang-berang sungai omnivora juga mengonsumsi tumbuhan air'],
  ['REL12','KapokTree','AmazonFruitBat','Kelelawar memakan nektar/buah pohon kapuk'],
  ['REL13','LianaVine','SpiderMonkey','Monyet memakan buah tumbuhan merambat'],
  ['REL14','AmazonGrasshopper','AmazonTreeFrog','Katak pohon memangsa belalang'],
  ['REL15','AmazonGrasshopper','SpiderMonkey','Exception: Monyet omnivora memangsa serangga'],
  ['REL16','LeafcutterAnt','PoisonDartFrog','Katak panah beracun memangsa semut'],
  ['REL17','AmazonFruitBat','EmeraldTreeBoa','Ular pohon memangsa kelelawar'],
  ['REL18','Capybara','Piranha','Piranha memangsa hewan perairan'],
  ['REL19','BrazilianTapir','Jaguar','Jaguar memangsa tapir'],
  ['REL20','BrazilianTapir','Puma','Puma memangsa tapir muda'],
  ['REL21','Capybara','Jaguar','Jaguar memangsa kapibara'],
  ['REL22','Capybara','GreenAnaconda','Anakonda hijau memangsa kapibara'],
  ['REL23','Capybara','BlackCaiman','Black Caiman memangsa kapibara'],
  ['REL24','GiantRiverOtter','BlackCaiman','Black Caiman memangsa berang-berang sungai'],
  ['REL25','GiantRiverOtter','GreenAnaconda','Anakonda hijau memangsa berang-berang sungai'],
  ['REL26','SpiderMonkey','HarpyEagle','Elang Harpy memangsa monyet kanopi'],
  ['REL27','SpiderMonkey','BoaConstrictor','Boa pembelit memangsa monyet'],
  ['REL28','ThreeToedSloth','HarpyEagle','Elang Harpy memangsa kungkang'],
  ['REL29','ScarletMacaw','HarpyEagle','Elang Harpy memangsa makaw'],
  ['REL30','ScarletMacaw','BoaConstrictor','Boa pembelit memangsa burung besar'],
  ['REL31','AmazonTreeFrog','EmeraldTreeBoa','Ular pohon memangsa katak pohon'],
  ['REL32','Ocelot','Jaguar','Jaguar mendominasi/memangsa karnivora kecil'],
  ['REL33','Piranha','BlackCaiman','Black Caiman memangsa piranha'],
  ['REL34','Piranha','GiantRiverOtter','Berang-berang sungai memangsa piranha'],
  ['REL45','Jaguar','SaprotrophicFungi','Cyclic Edge: Sisa organik predator puncak diurai jamur'],
  ['REL46','KapokTree','RainforestTermite','Cyclic Edge: Kayu mati pohon kapuk diurai rayap']
] AS r
MATCH (a:Individual {name: r[1]}), (b:Individual {name: r[2]})
MERGE (a)-[e:MENGALIRKAN_ENERGI_KE]->(b)
SET e.relId = r[0], e.catatan = r[3], e.karakteristikOWL = 'Transitive';

// DIMAKAN_OLEH (REL35-REL38; arah terbalik menggantikan memangsa)
UNWIND [
  ['REL35','BrazilianTapir','Jaguar','Tapir dimangsa langsung oleh Jaguar'],
  ['REL36','BrazilianTapir','Puma','Tapir dimangsa langsung oleh Puma'],
  ['REL37','ScarletMacaw','HarpyEagle','Makaw dimangsa langsung oleh Elang Harpy'],
  ['REL38','ScarletMacaw','BoaConstrictor','Makaw dimangsa langsung oleh Boa']
] AS r
MATCH (a:Individual {name: r[1]}), (b:Individual {name: r[2]})
MERGE (a)-[e:DIMAKAN_OLEH]->(b)
SET e.relId = r[0], e.catatan = r[3], e.karakteristikOWL = 'Inverse of memangsa';

// BERKOMPETISI_PAKAN_DENGAN (REL39-REL41; disimpan satu arah)
UNWIND [
  ['REL39','BlackCaiman','GreenAnaconda','Kompetisi predator puncak di zona Riverine (Capybara & RiverOtter)'],
  ['REL40','Jaguar','Puma','Kompetisi predator terestrial memperebutkan Tapir'],
  ['REL41','HarpyEagle','BoaConstrictor','Kompetisi memangsa SpiderMonkey dan ScarletMacaw']
] AS r
MATCH (a:Individual {name: r[1]}), (b:Individual {name: r[2]})
MERGE (a)-[e:BERKOMPETISI_PAKAN_DENGAN]->(b)
SET e.relId = r[0], e.catatan = r[3], e.karakteristikOWL = 'Symmetric';

// DIKECUALIKAN_DARI_DIET_MURNI (REL42-REL44)
UNWIND [
  ['REL42','SpiderMonkey','KonsumenPrimer','Omnivora lintas trofik di kelas KonsumenPrimer'],
  ['REL43','GiantRiverOtter','KonsumenSekunder','Omnivora pemakan ikan sekaligus tumbuhan air'],
  ['REL44','Piranha','KonsumenSekunder','Omnivora pemakan daging dan buah jatuh']
] AS r
MATCH (a:Individual {name: r[1]}), (c:Class {name: r[2]})
MERGE (a)-[e:DIKECUALIKAN_DARI_DIET_MURNI]->(c)
SET e.relId = r[0], e.catatan = r[3], e.karakteristikOWL = 'Exception Rule';

// MENDAUR_ULANG_NUTRISI_UNTUK (REL47-REL50)
UNWIND [
  ['REL47','SaprotrophicFungi','WildFigTree','Nutrisi hasil dekomposisi diserap kembali oleh pohon ara'],
  ['REL48','SoilBacteria','BrazilNutTree','Bakteri tanah mengembalikan hara ke pohon kacang Brazil'],
  ['REL49','AmazonEarthworm','Rattan','Cacing tanah menyuburkan tanah bagi pertumbuhan rotan'],
  ['REL50','RainforestTermite','KapokTree','Rayap mendaur ulang selulosa kayu kembali ke ekosistem pohon']
] AS r
MATCH (a:Individual {name: r[1]}), (b:Individual {name: r[2]})
MERGE (a)-[e:MENDAUR_ULANG_NUTRISI_UNTUK]->(b)
SET e.relId = r[0], e.catatan = r[3], e.karakteristikOWL = 'Cyclic Return';

// TERANCAM_OLEH (REL51-REL54)
UNWIND [
  ['REL51','KapokTree','ForestFire2019','Pohon kanopi rentan kebakaran hutan'],
  ['REL52','BrazilNutTree','Deforestation','Pohon kacang Brazil terancam penebangan hutan'],
  ['REL53','ScarletMacaw','ForestFire2019','Habitat makaw di kanopi terganggu kebakaran'],
  ['REL54','ThreeToedSloth','Deforestation','Kungkang kehilangan pohon pakan akibat deforestasi']
] AS r
MATCH (a:Individual {name: r[1]}), (b:Individual {name: r[2]})
MERGE (a)-[e:TERANCAM_OLEH]->(b)
SET e.relId = r[0], e.catatan = r[3], e.karakteristikOWL = 'Environmental Threat';

// Validasi jumlah node & relasi (Class=13, Individual=35, relasi domain=54)
MATCH (n)
RETURN labels(n)[0] AS label, count(*) AS jumlah
ORDER BY label;

MATCH ()-[r]->()
RETURN type(r) AS tipeRelasi, count(*) AS jumlah
ORDER BY tipeRelasi;

// Bagian 3: Query CQ1-CQ8 dan query pendukung

// CQ1: ProdusenPrimer beserta zonaHabitat dan sumber energinya (8 baris)
MATCH (i:Individual)-[:INSTANCE_OF]->(c:Class)-[:IS_A*0..]->(:Class {name:'ProdusenPrimer'})
RETURN i.name                                              AS produsen,
       c.name                                              AS kelasSpesifik,
       i.zonaHabitat                                       AS zonaHabitat,
       i.keterangan                                        AS fungsiEkologis,
       [(i)-[:MENGALIRKAN_ENERGI_KE]->(t) | t.name]        AS menjadiSumberEnergiBagi
ORDER BY zonaHabitat, produsen;

// CQ2: Pemangsa langsung BrazilianTapir dan ScarletMacaw
MATCH (pemangsa:Individual)<-[:DIMAKAN_OLEH]-(mangsa:Individual)
WHERE mangsa.name IN ['BrazilianTapir', 'ScarletMacaw']
RETURN mangsa.name AS mangsa, collect(pemangsa.name) AS pemangsaLangsung
ORDER BY mangsa;

// CQ2b: Konsistensi DIMAKAN_OLEH dan MENGALIRKAN_ENERGI_KE ke Konsumen
MATCH (mangsa:Individual)-[r:DIMAKAN_OLEH|MENGALIRKAN_ENERGI_KE]->(pemangsa:Individual)
WHERE mangsa.name IN ['BrazilianTapir', 'ScarletMacaw']
  AND EXISTS { (pemangsa)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
RETURN mangsa.name                 AS mangsa,
       pemangsa.name               AS pemangsaLangsung,
       collect(DISTINCT type(r))   AS dibuktikanOleh
ORDER BY mangsa, pemangsaLangsung;

// CQ3: Aliran energi langsung dan transitif dari WildFigTree dan Rattan
// CQ3a: Tabel jarak langkah
MATCH p = (src:Individual)-[:MENGALIRKAN_ENERGI_KE*1..]->(t:Individual)
WHERE src.name IN ['WildFigTree', 'Rattan']
WITH src, t, min(length(p)) AS jarak
RETURN src.name AS sumber,
       t.name   AS penerimaEnergi,
       jarak    AS jumlahLangkah,
       CASE WHEN jarak = 1 THEN 'langsung' ELSE 'tidak langsung (transitif)' END AS jenis,
       NOT EXISTS { (t)-[:MENGALIRKAN_ENERGI_KE]->(:Individual) }                  AS ujungRantai
ORDER BY sumber, jumlahLangkah, penerimaEnergi;

// CQ3b: Tampilan graf
MATCH p = (src:Individual)-[:MENGALIRKAN_ENERGI_KE*1..]->(:Individual)
WHERE src.name IN ['WildFigTree', 'Rattan']
RETURN p;

// CQ4: Klasifikasi PredatorPuncak lewat pola query (6 baris)
// CQ4a: Klasifikasi lewat pola query
MATCH (mangsa:Individual)-[:MENGALIRKAN_ENERGI_KE|DIMAKAN_OLEH]->(i:Individual)
WHERE i.statusPredatorAlami = true
  AND EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
  AND EXISTS { (mangsa)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
RETURN i.name                       AS predatorPuncak,
       i.zonaHabitat                AS zonaHabitat,
       collect(DISTINCT mangsa.name) AS memangsaKonsumen
ORDER BY predatorPuncak;

// CQ4b (opsional): Materialisasi edge PredatorPuncak
MATCH (pp:Class {name:'PredatorPuncak'})
MATCH (i:Individual)
WHERE i.statusPredatorAlami = true
  AND EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
  AND EXISTS {
        MATCH (mangsa:Individual)-[:MENGALIRKAN_ENERGI_KE|DIMAKAN_OLEH]->(i)
        WHERE EXISTS { (mangsa)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
      }
MERGE (i)-[r:INSTANCE_OF]->(pp)
SET r.inferred = true
RETURN i.name AS ditandaiSebagaiPredatorPuncak;

// CQ4c: Hapus materialisasi PredatorPuncak
MATCH (:Individual)-[r:INSTANCE_OF {inferred:true}]->(:Class)
DELETE r;

// CQ5: Default pola makan kelas vs override individu (exception)
// CQ5a: Override nilai individu vs default kelas
MATCH (i:Individual)-[:INSTANCE_OF]->(c:Class)
WHERE EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
  AND coalesce(c.tipeClassOWL, '') <> 'Defined Class (EquivalentTo)'
MATCH p = (c)-[:IS_A*0..]->(anc:Class)
WHERE anc.polaMakanDefault IS NOT NULL
WITH i, c, anc, length(p) AS jarak
ORDER BY jarak
WITH i, c, collect(anc)[0] AS kelasDefault
WITH i, c, kelasDefault,
     kelasDefault.polaMakanDefault               AS polaDefault,
     coalesce(i.polaMakan, kelasDefault.polaMakanDefault) AS polaEfektif
WHERE polaEfektif <> polaDefault
RETURN i.name                 AS organisme,
       c.name                 AS kelas,
       polaDefault            AS defaultKelas,
       kelasDefault.name      AS defaultDiwarisiDari,
       polaEfektif            AS polaMakanAktual,
       [(i)-[:DIKECUALIKAN_DARI_DIET_MURNI]->(x:Class) | x.name] AS tercatatExceptionDari
ORDER BY kelas, organisme;

// CQ5b: Pola makan efektif seluruh konsumen
MATCH (i:Individual)-[:INSTANCE_OF]->(c:Class)
WHERE EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
  AND coalesce(c.tipeClassOWL, '') <> 'Defined Class (EquivalentTo)'
MATCH p = (c)-[:IS_A*0..]->(anc:Class)
WHERE anc.polaMakanDefault IS NOT NULL
WITH i, c, anc, length(p) AS jarak
ORDER BY jarak
WITH i, c, collect(anc)[0] AS kelasDefault
RETURN i.name AS organisme,
       c.name AS kelas,
       kelasDefault.polaMakanDefault AS defaultKelas,
       i.polaMakan AS nilaiIndividu,
       coalesce(i.polaMakan, kelasDefault.polaMakanDefault) AS polaEfektif,
       CASE
         WHEN i.polaMakan IS NULL                          THEN 'DEFAULT (diwarisi)'
         WHEN i.polaMakan = kelasDefault.polaMakanDefault  THEN 'sesuai default'
         ELSE 'EXCEPTION (override)'
       END AS status
ORDER BY kelas, organisme;

// CQ5c: Omnivora struktural dari relasi energi
MATCH (i:Individual)
WHERE EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
MATCH (prod:Individual)-[:MENGALIRKAN_ENERGI_KE]->(i)
WHERE EXISTS { (prod)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'ProdusenPrimer'}) }
MATCH (kons:Individual)-[:MENGALIRKAN_ENERGI_KE]->(i)
WHERE EXISTS { (kons)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
RETURN i.name                     AS omnivoraStruktural,
       i.polaMakan                AS polaMakanTercatat,
       collect(DISTINCT prod.name) AS makanProdusen,
       collect(DISTINCT kons.name) AS makanKonsumen
ORDER BY omnivoraStruktural;

// CQ6: Kompetisi dua arah di zona Riverine
MATCH (a:Individual)-[:BERKOMPETISI_PAKAN_DENGAN]-(b:Individual)
WHERE a.zonaHabitat = 'Riverine' AND b.zonaHabitat = 'Riverine'
RETURN a.name AS predator,
       b.name AS berkompetisiDengan,
       [(prey:Individual)-[:MENGALIRKAN_ENERGI_KE]->(a)
          WHERE EXISTS { (prey)-[:MENGALIRKAN_ENERGI_KE]->(b) } | prey.name] AS pakanBersama
ORDER BY predator;

// CQ6b: Potensi kompetisi dari pakan bersama di Riverine
MATCH (a:Individual)<-[:MENGALIRKAN_ENERGI_KE]-(prey:Individual)-[:MENGALIRKAN_ENERGI_KE]->(b:Individual)
WHERE a.name < b.name
  AND a.zonaHabitat = 'Riverine' AND b.zonaHabitat = 'Riverine'
  AND EXISTS { (prey)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
  AND EXISTS { (a)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
  AND EXISTS { (b)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Konsumen'}) }
RETURN a.name AS predatorA,
       b.name AS predatorB,
       collect(DISTINCT prey.name) AS pakanBersama,
       EXISTS { (a)-[:BERKOMPETISI_PAKAN_DENGAN]-(b) } AS tercatatEksplisit
ORDER BY predatorA, predatorB;

// CQ7: Siklus daur ulang nutrisi pengurai ke ProdusenPrimer
MATCH (d:Individual)-[:MENDAUR_ULANG_NUTRISI_UNTUK]->(p:Individual)
WHERE EXISTS { (d)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Pengurai'}) }
  AND EXISTS { (p)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'ProdusenPrimer'}) }
OPTIONAL MATCH balik = shortestPath((p)-[:MENGALIRKAN_ENERGI_KE*1..]->(d))
RETURN d.name AS pengurai,
       p.name AS produsenPenerimaNutrisi,
       balik IS NOT NULL AS siklusTertutup,
       CASE WHEN balik IS NULL THEN null
            ELSE [d.name] + [n IN nodes(balik) | n.name] END AS jalurSiklus
ORDER BY pengurai;

// CQ7b: Pengurai yang terhubung aliran masuk dari produsen
MATCH (d:Individual)-[:MENDAUR_ULANG_NUTRISI_UNTUK]->(p:Individual)
WHERE EXISTS { (d)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'Pengurai'}) }
MATCH masuk = (asal:Individual)-[:MENGALIRKAN_ENERGI_KE*1..]->(d)
WHERE EXISTS { (asal)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'ProdusenPrimer'}) }
RETURN d.name AS pengurai,
       p.name AS mengembalikanNutrisiKe,
       collect(DISTINCT asal.name) AS menerimaMateriOrganikDariRantai
ORDER BY pengurai;

// CQ7c: Tampilan graf siklus tertutup
MATCH siklus = (d:Individual)-[:MENDAUR_ULANG_NUTRISI_UNTUK]->(:Individual)-[:MENGALIRKAN_ENERGI_KE*1..6]->(d)
RETURN siklus;

// CQ8: Spesies Canopy tanpa atribut rentanKekeringanApi
// CQ8a
MATCH (i:Individual)
WHERE i.zonaHabitat = 'Canopy'
  AND EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'OrganismeBiotik'}) }
  AND i.rentanKekeringanApi IS NULL
RETURN i.name AS spesiesCanopyTanpaDataApi,
       [(i)-[:INSTANCE_OF]->(c:Class) | c.name][0] AS kelas
ORDER BY spesiesCanopyTanpaDataApi;

// CQ8b: Ringkasan status kerentanan api (3 nilai)
MATCH (i:Individual)
WHERE i.zonaHabitat = 'Canopy'
  AND EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'OrganismeBiotik'}) }
RETURN coalesce(toString(i.rentanKekeringanApi), 'TIDAK DIKETAHUI') AS rentanKekeringanApi,
       count(*) AS jumlah,
       collect(i.name) AS spesies
ORDER BY rentanKekeringanApi;

// CQ8c: Efek three-valued logic pada NOT null
MATCH (i:Individual)
WHERE i.zonaHabitat = 'Canopy'
  AND EXISTS { (i)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(:Class {name:'OrganismeBiotik'}) }
  AND NOT i.rentanKekeringanApi
RETURN i.name AS dianggapTidakRentan;

// Q9a: Jalur terpendek AmazonAlgae ke BlackCaiman
MATCH jalur = shortestPath(
  (:Individual {name:'AmazonAlgae'})-[:MENGALIRKAN_ENERGI_KE*]->(:Individual {name:'BlackCaiman'}))
RETURN [n IN nodes(jalur) | n.name] AS rantaiMakanan, length(jalur) AS panjang;

// Q9b: Semua jalur alternatif jaring makanan
MATCH jalur = (s:Individual)-[:MENGALIRKAN_ENERGI_KE*1..6]->(t:Individual)
WHERE [s.name, t.name] IN [['AmazonShrub','Jaguar'], ['AmazonAlgae','BlackCaiman']]
RETURN s.name AS dari, t.name AS ke,
       [n IN nodes(jalur) | n.name] AS jalur, length(jalur) AS panjang
ORDER BY dari, panjang;

// Q10: Dampak kaskade ancaman ekologis
MATCH (a:Individual)<-[:TERANCAM_OLEH]-(korban:Individual)
OPTIONAL MATCH (korban)-[:MENGALIRKAN_ENERGI_KE*1..]->(terdampak:Individual)
RETURN a.name AS ancaman,
       collect(DISTINCT korban.name)    AS terancamLangsung,
       collect(DISTINCT terdampak.name) AS terdampakTidakLangsung
ORDER BY ancaman;

// Q11: Jumlah individu langsung vs termasuk subclass
MATCH (c:Class)
OPTIONAL MATCH (i:Individual)-[:INSTANCE_OF]->(:Class)-[:IS_A*0..]->(c)
WITH c, count(DISTINCT i) AS totalTermasukSubclass
RETURN c.name AS kelas, c.level AS level,
       size([(x:Individual)-[:INSTANCE_OF]->(c) | x]) AS anggotaLangsung,
       totalTermasukSubclass
ORDER BY level, kelas;

// Q12: Hierarki class untuk tampilan graf
MATCH p = (:Class)-[:IS_A*1..]->(:Class {name:'KomponenEkosistemAmazon'})
RETURN p;

// Bagian 4: Skenario modifikasi saat demo (hapus // untuk menjalankan)

// M1: Tambah Agouti tanpa polaMakan (mewarisi default KonsumenPrimer)
// MERGE (a:Individual {name:'Agouti'})
// SET a += {entityId:'IND36', tingkatTrofikAngka:2, zonaHabitat:'ForestFloor',
//           statusPredatorAlami:false, rentanKekeringanApi:true,
//           keterangan:'DEMO: pengerat penyebar biji kacang Brazil'}
// WITH a
// MATCH (c:Class {name:'KonsumenPrimer'})
// MERGE (a)-[:INSTANCE_OF]->(c)
// WITH a
// MATCH (bn:Individual {name:'BrazilNutTree'}), (j:Individual {name:'Jaguar'}), (o:Individual {name:'Ocelot'})
// MERGE (bn)-[:MENGALIRKAN_ENERGI_KE {relId:'DEMO01'}]->(a)
// MERGE (a)-[:MENGALIRKAN_ENERGI_KE {relId:'DEMO02'}]->(j)
// MERGE (a)-[:MENGALIRKAN_ENERGI_KE {relId:'DEMO03'}]->(o)
// RETURN a;

// M2: Tambah relasi WildFigTree -> Piranha
// MATCH (f:Individual {name:'WildFigTree'}), (p:Individual {name:'Piranha'})
// MERGE (f)-[e:MENGALIRKAN_ENERGI_KE]->(p)
// SET e.relId = 'DEMO04', e.catatan = 'DEMO: buah ara jatuh dimakan piranha'
// RETURN f.name, type(e), p.name;

// M3: Tambah HowlerMonkey di Canopy tanpa data api
// MERGE (h:Individual {name:'HowlerMonkey'})
// SET h += {entityId:'IND37', tingkatTrofikAngka:2, polaMakan:'Herbivore',
//           zonaHabitat:'Canopy', statusPredatorAlami:false,
//           keterangan:'DEMO: monyet pemakan daun & buah ara'}
// WITH h
// MATCH (c:Class {name:'KonsumenPrimer'}), (f:Individual {name:'WildFigTree'}), (he:Individual {name:'HarpyEagle'})
// MERGE (h)-[:INSTANCE_OF]->(c)
// MERGE (f)-[:MENGALIRKAN_ENERGI_KE {relId:'DEMO05'}]->(h)
// MERGE (h)-[:MENGALIRKAN_ENERGI_KE {relId:'DEMO06'}]->(he)
// RETURN h;

// M4: Set Ocelot.statusPredatorAlami = true
// MATCH (o:Individual {name:'Ocelot'})
// SET o.statusPredatorAlami = true
// RETURN o.name, o.statusPredatorAlami;

// Rollback demo ke data awal
// MATCH (n:Individual) WHERE n.name IN ['Agouti', 'HowlerMonkey']
// DETACH DELETE n;

// MATCH ()-[e:MENGALIRKAN_ENERGI_KE]->() WHERE e.relId STARTS WITH 'DEMO'
// DELETE e;

// MATCH (o:Individual {name:'Ocelot'})
// SET o.statusPredatorAlami = false;
