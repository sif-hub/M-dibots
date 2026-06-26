-- ============================================================
-- MédiBot Cameroun — Base de données PostgreSQL Complète
-- ============================================================

-- ── Extensions ────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ── USERS ─────────────────────────────────────────────────
CREATE TABLE users (
    id            SERIAL PRIMARY KEY,
    email         VARCHAR(255) UNIQUE NOT NULL,
    username      VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name    VARCHAR(100) NOT NULL,
    last_name     VARCHAR(100) NOT NULL,
    phone         VARCHAR(20),
    role          VARCHAR(20) DEFAULT 'patient' CHECK (role IN ('patient','doctor','admin')),
    is_active     BOOLEAN DEFAULT TRUE,
    created_at    TIMESTAMP DEFAULT NOW(),
    last_login    TIMESTAMP
);

-- ── PATIENTS ──────────────────────────────────────────────
CREATE TABLE patients (
    id                  SERIAL PRIMARY KEY,
    user_id             INTEGER UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    birth_date          DATE NOT NULL,
    age                 INTEGER,
    gender              VARCHAR(1) NOT NULL CHECK (gender IN ('M','F')),
    height_cm           NUMERIC(5,1),
    weight_kg           NUMERIC(5,1),
    bmi                 NUMERIC(4,1),
    blood_group         VARCHAR(5),
    city                VARCHAR(100),
    region              VARCHAR(100),
    language_pref       VARCHAR(20) DEFAULT 'fr',
    emergency_name      VARCHAR(100),
    emergency_phone     VARCHAR(20),
    created_at          TIMESTAMP DEFAULT NOW()
);

-- ── ANTÉCÉDENTS ───────────────────────────────────────────
CREATE TABLE medical_history (
    id           SERIAL PRIMARY KEY,
    patient_id   INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    type         VARCHAR(50) NOT NULL,   -- diabetes, hypertension, asthma, sickle_cell, hiv, allergy, pregnancy, surgery
    description  TEXT NOT NULL,
    is_active    BOOLEAN DEFAULT TRUE,
    since_date   DATE,
    created_at   TIMESTAMP DEFAULT NOW()
);

-- ── MÉDICAMENTS EN COURS ──────────────────────────────────
CREATE TABLE medications (
    id          SERIAL PRIMARY KEY,
    patient_id  INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    name        VARCHAR(255) NOT NULL,
    dosage      VARCHAR(100),
    frequency   VARCHAR(100),
    is_active   BOOLEAN DEFAULT TRUE,
    created_at  TIMESTAMP DEFAULT NOW()
);

-- ── SYMPTÔMES (base de connaissance) ──────────────────────
CREATE TABLE symptoms (
    id          SERIAL PRIMARY KEY,
    code        VARCHAR(50) UNIQUE NOT NULL,
    name_fr     VARCHAR(255) NOT NULL,
    name_en     VARCHAR(255) NOT NULL,
    name_fulf   VARCHAR(255),
    name_ewondo VARCHAR(255),
    name_bulu   VARCHAR(255),
    name_bassa  VARCHAR(255),
    name_hausa  VARCHAR(255),
    category    VARCHAR(50),   -- general, respiratory, digestive, neurological, urinary, skin
    is_urgent   BOOLEAN DEFAULT FALSE,
    severity    VARCHAR(20) DEFAULT 'mild' CHECK (severity IN ('mild','moderate','severe'))
);

-- ── MALADIES (base de connaissance) ───────────────────────
CREATE TABLE diseases (
    id                   SERIAL PRIMARY KEY,
    code                 VARCHAR(50) UNIQUE NOT NULL,
    icd10                VARCHAR(10),
    name_fr              VARCHAR(255) NOT NULL,
    name_en              VARCHAR(255) NOT NULL,
    name_fulf            VARCHAR(255),
    description_fr       TEXT,
    description_en       TEXT,
    cause_fr             TEXT,
    severity             VARCHAR(20) DEFAULT 'moderate' CHECK (severity IN ('low','moderate','high','critical')),
    transmission         VARCHAR(50),
    prevalence_cameroon  NUMERIC(5,2),   -- %
    incubation_days      INTEGER,
    is_priority          BOOLEAN DEFAULT FALSE
);

-- ── SYMPTÔME ↔ MALADIE (poids IA) ────────────────────────
CREATE TABLE symptom_disease (
    id               SERIAL PRIMARY KEY,
    symptom_id       INTEGER NOT NULL REFERENCES symptoms(id) ON DELETE CASCADE,
    disease_id       INTEGER NOT NULL REFERENCES diseases(id) ON DELETE CASCADE,
    weight           NUMERIC(3,2) NOT NULL DEFAULT 0.5,  -- 0.0 à 1.0
    frequency_pct    NUMERIC(5,2),                        -- % patients avec ce symptôme
    is_key           BOOLEAN DEFAULT FALSE,                -- symptôme clé
    UNIQUE(symptom_id, disease_id)
);

-- ── FACTEURS DE RISQUE ────────────────────────────────────
CREATE TABLE risk_factors (
    id             SERIAL PRIMARY KEY,
    disease_id     INTEGER NOT NULL REFERENCES diseases(id) ON DELETE CASCADE,
    factor_type    VARCHAR(50),   -- age_child, age_elderly, pregnancy, diabetes, hiv, sickle_cell, region
    description_fr TEXT,
    boost_pct      NUMERIC(5,2)   -- % d'augmentation du score
);

-- ── TRAITEMENTS DE 1ÈRE INTENTION ────────────────────────
CREATE TABLE treatments (
    id               SERIAL PRIMARY KEY,
    disease_id       INTEGER NOT NULL REFERENCES diseases(id) ON DELETE CASCADE,
    drug_name        VARCHAR(255) NOT NULL,
    dosage_fr        TEXT,
    duration_days    INTEGER,
    route            VARCHAR(50),   -- oral, iv, im
    contraindications TEXT,
    notes_fr         TEXT
);

-- ── SIGNES D'ALARME ───────────────────────────────────────
CREATE TABLE warning_signs (
    id          SERIAL PRIMARY KEY,
    disease_id  INTEGER NOT NULL REFERENCES diseases(id) ON DELETE CASCADE,
    sign_fr     TEXT NOT NULL,
    sign_en     TEXT,
    is_critical BOOLEAN DEFAULT FALSE
);

-- ── ANALYSES MÉDICALES ────────────────────────────────────
CREATE TABLE analyses (
    id               SERIAL PRIMARY KEY,
    patient_id       INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    symptoms_json    JSONB NOT NULL,    -- ["fever","cough",...]
    temperature      NUMERIC(4,1),
    blood_pressure   VARCHAR(20),
    heart_rate       INTEGER,
    duration_days    INTEGER,
    notes            TEXT,
    language         VARCHAR(20) DEFAULT 'fr',
    confidence       NUMERIC(3,2),
    severity_level   VARCHAR(20),
    urgency_level    VARCHAR(50),
    created_at       TIMESTAMP DEFAULT NOW()
);

-- ── RÉSULTATS (maladies probables) ────────────────────────
CREATE TABLE analysis_results (
    id               SERIAL PRIMARY KEY,
    analysis_id      INTEGER NOT NULL REFERENCES analyses(id) ON DELETE CASCADE,
    disease_id       INTEGER NOT NULL REFERENCES diseases(id),
    probability_pct  NUMERIC(5,2),
    confidence_score NUMERIC(3,2),
    matching_count   INTEGER,
    rank             INTEGER,
    reasoning_fr     TEXT
);

-- ── CONSEILS ──────────────────────────────────────────────
CREATE TABLE advice (
    id          SERIAL PRIMARY KEY,
    analysis_id INTEGER NOT NULL REFERENCES analyses(id) ON DELETE CASCADE,
    category    VARCHAR(50),   -- hydration, rest, consultation, urgent
    text_fr     TEXT NOT NULL,
    text_en     TEXT,
    priority    INTEGER DEFAULT 0
);

-- ── AUDIT LOG ─────────────────────────────────────────────
CREATE TABLE audit_log (
    id         SERIAL PRIMARY KEY,
    user_id    INTEGER REFERENCES users(id),
    action     VARCHAR(100),
    entity     VARCHAR(50),
    entity_id  INTEGER,
    ip         VARCHAR(50),
    created_at TIMESTAMP DEFAULT NOW()
);

-- ============================================================
-- INDEX
-- ============================================================
CREATE INDEX idx_patients_user    ON patients(user_id);
CREATE INDEX idx_analyses_patient ON analyses(patient_id);
CREATE INDEX idx_results_analysis ON analysis_results(analysis_id);
CREATE INDEX idx_sd_symptom       ON symptom_disease(symptom_id);
CREATE INDEX idx_sd_disease       ON symptom_disease(disease_id);
CREATE INDEX idx_symptoms_code    ON symptoms(code);
CREATE INDEX idx_diseases_code    ON diseases(code);

-- ============================================================
-- DONNÉES DE BASE — SYMPTÔMES
-- ============================================================
INSERT INTO symptoms (code, name_fr, name_en, category, is_urgent, severity) VALUES
('fever',        'Fièvre',                  'Fever',               'general',       false, 'moderate'),
('chills',       'Frissons',                'Chills',              'general',       false, 'mild'),
('fatigue',      'Fatigue intense',         'Fatigue',             'general',       false, 'mild'),
('body_aches',   'Douleurs corporelles',    'Body aches',          'general',       false, 'mild'),
('sweating',     'Sueurs nocturnes',        'Night sweats',        'general',       false, 'mild'),
('weight_loss',  'Perte de poids',          'Weight loss',         'general',       false, 'moderate'),
('pallor',       'Pâleur',                  'Pallor',              'general',       false, 'moderate'),
('cough',        'Toux',                    'Cough',               'respiratory',   false, 'mild'),
('breathless',   'Essoufflement',           'Shortness of breath', 'respiratory',   true,  'severe'),
('chest_pain',   'Douleur thoracique',      'Chest pain',          'respiratory',   true,  'severe'),
('runny_nose',   'Nez qui coule',           'Runny nose',          'respiratory',   false, 'mild'),
('sore_throat',  'Maux de gorge',           'Sore throat',         'respiratory',   false, 'mild'),
('headache',     'Maux de tête',            'Headache',            'neurological',  false, 'mild'),
('dizziness',    'Vertiges',                'Dizziness',           'neurological',  false, 'moderate'),
('confusion',    'Confusion mentale',       'Confusion',           'neurological',  true,  'severe'),
('neck_stiff',   'Raideur de nuque',        'Neck stiffness',      'neurological',  true,  'severe'),
('seizures',     'Convulsions',             'Seizures',            'neurological',  true,  'severe'),
('vomiting',     'Vomissements',            'Vomiting',            'digestive',     false, 'moderate'),
('diarrhea',     'Diarrhée',               'Diarrhea',            'digestive',     false, 'moderate'),
('abdominal',    'Douleurs abdominales',    'Abdominal pain',      'digestive',     false, 'moderate'),
('nausea',       'Nausées',                'Nausea',              'digestive',     false, 'mild'),
('jaundice',     'Jaunisse',               'Jaundice',            'digestive',     true,  'severe'),
('burn_urin',    'Brûlure urinaire',        'Burning urination',   'urinary',       false, 'moderate'),
('freq_urin',    'Urination fréquente',     'Frequent urination',  'urinary',       false, 'mild'),
('blood_urin',   'Sang dans urines',        'Blood in urine',      'urinary',       true,  'severe'),
('rash',         'Éruption cutanée',        'Skin rash',           'skin',          false, 'moderate'),
('itching',      'Démangeaisons',          'Itching',             'skin',          false, 'mild'),
('bleeding',     'Saignements',            'Bleeding',            'general',       true,  'severe'),
('joint_pain',   'Douleurs articulaires',   'Joint pain',          'general',       false, 'moderate'),
('eye_pain',     'Douleur oculaire',        'Eye pain',            'general',       false, 'moderate');

-- ============================================================
-- DONNÉES DE BASE — MALADIES PRIORITAIRES
-- ============================================================
INSERT INTO diseases (code,icd10,name_fr,name_en,description_fr,cause_fr,severity,transmission,prevalence_cameroon,incubation_days,is_priority) VALUES
('malaria','B50','Paludisme','Malaria',
 'Infection parasitaire transmise par les moustiques anophèles. Cause majeure de mortalité au Cameroun.',
 'Parasite Plasmodium (falciparum le plus grave)',
 'high','vector',85.0,14,true),

('typhoid','A01','Typhoïde','Typhoid fever',
 'Infection bactérienne sévère causée par Salmonella typhi via l''eau et aliments contaminés.',
 'Salmonella typhi',
 'high','fecal_oral',45.0,14,true),

('cholera','A00','Choléra','Cholera',
 'Diarrhée aqueuse sévère pouvant entraîner une déshydratation mortelle en heures.',
 'Vibrio cholerae',
 'critical','water',20.0,3,true),

('tuberculosis','A15','Tuberculose','Tuberculosis',
 'Infection bactérienne chronique des poumons, très contagieuse par voie aérienne.',
 'Mycobacterium tuberculosis',
 'high','airborne',30.0,42,true),

('pneumonia','J18','Pneumonie','Pneumonia',
 'Infection des poumons causée par bactéries, virus ou champignons.',
 'Streptococcus pneumoniae, virus influenza',
 'high','airborne',55.0,7,true),

('asthma','J45','Asthme','Asthma',
 'Maladie respiratoire chronique avec inflammations des voies aériennes.',
 'Allergie, pollution, facteurs génétiques',
 'moderate','non_contagious',25.0,NULL,true),

('covid19','U07','COVID-19','COVID-19',
 'Infection respiratoire virale causée par le coronavirus SARS-CoV-2.',
 'Virus SARS-CoV-2',
 'moderate','airborne',30.0,5,true),

('dengue','A90','Dengue','Dengue fever',
 'Fièvre virale transmise par les moustiques Aedes aegypti.',
 'Virus Dengue (4 sérotypes)',
 'moderate','vector',25.0,7,true),

('hepatitis_b','B16','Hépatite B','Hepatitis B',
 'Infection virale du foie transmise par le sang et les fluides corporels.',
 'Virus de l''hépatite B (VHB)',
 'high','blood',35.0,90,true),

('uti','N39','Infection urinaire','Urinary tract infection',
 'Infection bactérienne de la vessie ou des voies urinaires.',
 'Escherichia coli (80% des cas)',
 'moderate','non_contagious',40.0,3,true),

('gastroenteritis','A09','Gastro-entérite','Gastroenteritis',
 'Inflammation de l''estomac et intestins causant diarrhée et vomissements.',
 'Rotavirus, norovirus, bactéries',
 'moderate','fecal_oral',60.0,2,true),

('malnutrition','E46','Malnutrition','Malnutrition',
 'Déficience en nutriments essentiels causant retard de croissance et immunodépression.',
 'Alimentation insuffisante ou déséquilibrée',
 'high','non_contagious',30.0,NULL,true),

('hypertension','I10','Hypertension artérielle','Hypertension',
 'Pression artérielle chroniquement élevée, facteur de risque cardiovasculaire.',
 'Génétique, obésité, alimentation, stress',
 'moderate','non_contagious',35.0,NULL,true),

('diabetes','E11','Diabète','Diabetes',
 'Trouble métabolique caractérisé par une hyperglycémie chronique.',
 'Résistance à l''insuline (type 2), auto-immunité (type 1)',
 'moderate','non_contagious',10.0,NULL,true),

('sickle_cell','D57','Drépanocytose','Sickle cell disease',
 'Maladie génétique des globules rouges très fréquente en Afrique subsaharienne.',
 'Mutation génétique de l''hémoglobine',
 'high','non_contagious',20.0,NULL,true),

('meningitis','G03','Méningite','Meningitis',
 'Inflammation des méninges (enveloppes du cerveau), urgence médicale absolue.',
 'Neisseria meningitidis, Streptococcus pneumoniae',
 'critical','airborne',15.0,4,true),

('ari','J06','Infection respiratoire aiguë','Acute respiratory infection',
 'Ensemble des infections touchant les voies respiratoires supérieures et inférieures.',
 'Rhinovirus, adénovirus, bactéries',
 'low','airborne',70.0,3,true);

-- ============================================================
-- SYMPTÔME ↔ MALADIE (poids IA)
-- ============================================================
-- Paludisme
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='fever'),      (SELECT id FROM diseases WHERE code='malaria'),0.95,95,true),
((SELECT id FROM symptoms WHERE code='chills'),     (SELECT id FROM diseases WHERE code='malaria'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='headache'),   (SELECT id FROM diseases WHERE code='malaria'),0.80,80,false),
((SELECT id FROM symptoms WHERE code='body_aches'), (SELECT id FROM diseases WHERE code='malaria'),0.75,75,false),
((SELECT id FROM symptoms WHERE code='fatigue'),    (SELECT id FROM diseases WHERE code='malaria'),0.70,70,false),
((SELECT id FROM symptoms WHERE code='sweating'),   (SELECT id FROM diseases WHERE code='malaria'),0.80,80,true),
((SELECT id FROM symptoms WHERE code='vomiting'),   (SELECT id FROM diseases WHERE code='malaria'),0.60,60,false),
((SELECT id FROM symptoms WHERE code='pallor'),     (SELECT id FROM diseases WHERE code='malaria'),0.65,65,false);

-- Typhoïde
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='fever'),      (SELECT id FROM diseases WHERE code='typhoid'),0.95,95,true),
((SELECT id FROM symptoms WHERE code='headache'),   (SELECT id FROM diseases WHERE code='typhoid'),0.85,85,false),
((SELECT id FROM symptoms WHERE code='body_aches'), (SELECT id FROM diseases WHERE code='typhoid'),0.80,80,false),
((SELECT id FROM symptoms WHERE code='vomiting'),   (SELECT id FROM diseases WHERE code='typhoid'),0.70,70,false),
((SELECT id FROM symptoms WHERE code='diarrhea'),   (SELECT id FROM diseases WHERE code='typhoid'),0.65,65,false),
((SELECT id FROM symptoms WHERE code='abdominal'),  (SELECT id FROM diseases WHERE code='typhoid'),0.75,75,true),
((SELECT id FROM symptoms WHERE code='fatigue'),    (SELECT id FROM diseases WHERE code='typhoid'),0.80,80,false);

-- Choléra
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='diarrhea'),  (SELECT id FROM diseases WHERE code='cholera'),0.99,99,true),
((SELECT id FROM symptoms WHERE code='vomiting'),  (SELECT id FROM diseases WHERE code='cholera'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='fatigue'),   (SELECT id FROM diseases WHERE code='cholera'),0.75,75,false),
((SELECT id FROM symptoms WHERE code='body_aches'),(SELECT id FROM diseases WHERE code='cholera'),0.50,50,false);

-- Tuberculose
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='cough'),       (SELECT id FROM diseases WHERE code='tuberculosis'),0.95,95,true),
((SELECT id FROM symptoms WHERE code='weight_loss'), (SELECT id FROM diseases WHERE code='tuberculosis'),0.85,85,true),
((SELECT id FROM symptoms WHERE code='sweating'),    (SELECT id FROM diseases WHERE code='tuberculosis'),0.80,80,true),
((SELECT id FROM symptoms WHERE code='fatigue'),     (SELECT id FROM diseases WHERE code='tuberculosis'),0.80,80,false),
((SELECT id FROM symptoms WHERE code='fever'),       (SELECT id FROM diseases WHERE code='tuberculosis'),0.70,70,false),
((SELECT id FROM symptoms WHERE code='breathless'),  (SELECT id FROM diseases WHERE code='tuberculosis'),0.65,65,false),
((SELECT id FROM symptoms WHERE code='chest_pain'),  (SELECT id FROM diseases WHERE code='tuberculosis'),0.60,60,false);

-- Pneumonie
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='cough'),      (SELECT id FROM diseases WHERE code='pneumonia'),0.95,95,true),
((SELECT id FROM symptoms WHERE code='fever'),      (SELECT id FROM diseases WHERE code='pneumonia'),0.85,85,true),
((SELECT id FROM symptoms WHERE code='breathless'), (SELECT id FROM diseases WHERE code='pneumonia'),0.80,80,true),
((SELECT id FROM symptoms WHERE code='chest_pain'), (SELECT id FROM diseases WHERE code='pneumonia'),0.70,70,false),
((SELECT id FROM symptoms WHERE code='fatigue'),    (SELECT id FROM diseases WHERE code='pneumonia'),0.75,75,false),
((SELECT id FROM symptoms WHERE code='headache'),   (SELECT id FROM diseases WHERE code='pneumonia'),0.50,50,false);

-- COVID-19
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='fever'),       (SELECT id FROM diseases WHERE code='covid19'),0.80,80,true),
((SELECT id FROM symptoms WHERE code='cough'),       (SELECT id FROM diseases WHERE code='covid19'),0.85,85,true),
((SELECT id FROM symptoms WHERE code='fatigue'),     (SELECT id FROM diseases WHERE code='covid19'),0.75,75,false),
((SELECT id FROM symptoms WHERE code='breathless'),  (SELECT id FROM diseases WHERE code='covid19'),0.65,65,false),
((SELECT id FROM symptoms WHERE code='body_aches'),  (SELECT id FROM diseases WHERE code='covid19'),0.60,60,false),
((SELECT id FROM symptoms WHERE code='headache'),    (SELECT id FROM diseases WHERE code='covid19'),0.55,55,false),
((SELECT id FROM symptoms WHERE code='sore_throat'), (SELECT id FROM diseases WHERE code='covid19'),0.50,50,false);

-- Dengue
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='fever'),       (SELECT id FROM diseases WHERE code='dengue'),0.98,98,true),
((SELECT id FROM symptoms WHERE code='headache'),    (SELECT id FROM diseases WHERE code='dengue'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='body_aches'),  (SELECT id FROM diseases WHERE code='dengue'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='rash'),        (SELECT id FROM diseases WHERE code='dengue'),0.70,70,true),
((SELECT id FROM symptoms WHERE code='eye_pain'),    (SELECT id FROM diseases WHERE code='dengue'),0.75,75,true),
((SELECT id FROM symptoms WHERE code='vomiting'),    (SELECT id FROM diseases WHERE code='dengue'),0.60,60,false),
((SELECT id FROM symptoms WHERE code='joint_pain'),  (SELECT id FROM diseases WHERE code='dengue'),0.80,80,false),
((SELECT id FROM symptoms WHERE code='bleeding'),    (SELECT id FROM diseases WHERE code='dengue'),0.40,40,false);

-- Hépatite B
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='jaundice'),   (SELECT id FROM diseases WHERE code='hepatitis_b'),0.95,95,true),
((SELECT id FROM symptoms WHERE code='fatigue'),    (SELECT id FROM diseases WHERE code='hepatitis_b'),0.85,85,false),
((SELECT id FROM symptoms WHERE code='abdominal'),  (SELECT id FROM diseases WHERE code='hepatitis_b'),0.75,75,false),
((SELECT id FROM symptoms WHERE code='nausea'),     (SELECT id FROM diseases WHERE code='hepatitis_b'),0.70,70,false),
((SELECT id FROM symptoms WHERE code='fever'),      (SELECT id FROM diseases WHERE code='hepatitis_b'),0.55,55,false);

-- Infection urinaire
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='burn_urin'),  (SELECT id FROM diseases WHERE code='uti'),0.98,98,true),
((SELECT id FROM symptoms WHERE code='freq_urin'),  (SELECT id FROM diseases WHERE code='uti'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='blood_urin'), (SELECT id FROM diseases WHERE code='uti'),0.60,60,false),
((SELECT id FROM symptoms WHERE code='abdominal'),  (SELECT id FROM diseases WHERE code='uti'),0.65,65,false),
((SELECT id FROM symptoms WHERE code='fever'),      (SELECT id FROM diseases WHERE code='uti'),0.45,45,false);

-- Gastro-entérite
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='vomiting'),  (SELECT id FROM diseases WHERE code='gastroenteritis'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='diarrhea'),  (SELECT id FROM diseases WHERE code='gastroenteritis'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='nausea'),    (SELECT id FROM diseases WHERE code='gastroenteritis'),0.85,85,false),
((SELECT id FROM symptoms WHERE code='abdominal'), (SELECT id FROM diseases WHERE code='gastroenteritis'),0.80,80,false),
((SELECT id FROM symptoms WHERE code='fever'),     (SELECT id FROM diseases WHERE code='gastroenteritis'),0.55,55,false);

-- Méningite
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='fever'),      (SELECT id FROM diseases WHERE code='meningitis'),0.95,95,true),
((SELECT id FROM symptoms WHERE code='headache'),   (SELECT id FROM diseases WHERE code='meningitis'),0.95,95,true),
((SELECT id FROM symptoms WHERE code='neck_stiff'), (SELECT id FROM diseases WHERE code='meningitis'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='vomiting'),   (SELECT id FROM diseases WHERE code='meningitis'),0.70,70,false),
((SELECT id FROM symptoms WHERE code='confusion'),  (SELECT id FROM diseases WHERE code='meningitis'),0.65,65,true),
((SELECT id FROM symptoms WHERE code='seizures'),   (SELECT id FROM diseases WHERE code='meningitis'),0.45,45,false);

-- IRAs
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='cough'),       (SELECT id FROM diseases WHERE code='ari'),0.90,90,true),
((SELECT id FROM symptoms WHERE code='runny_nose'),  (SELECT id FROM diseases WHERE code='ari'),0.85,85,false),
((SELECT id FROM symptoms WHERE code='sore_throat'), (SELECT id FROM diseases WHERE code='ari'),0.80,80,false),
((SELECT id FROM symptoms WHERE code='fever'),       (SELECT id FROM diseases WHERE code='ari'),0.60,60,false),
((SELECT id FROM symptoms WHERE code='fatigue'),     (SELECT id FROM diseases WHERE code='ari'),0.55,55,false);

-- Hypertension
INSERT INTO symptom_disease (symptom_id,disease_id,weight,frequency_pct,is_key) VALUES
((SELECT id FROM symptoms WHERE code='headache'),  (SELECT id FROM diseases WHERE code='hypertension'),0.70,70,true),
((SELECT id FROM symptoms WHERE code='dizziness'), (SELECT id FROM diseases WHERE code='hypertension'),0.65,65,false),
((SELECT id FROM symptoms WHERE code='chest_pain'),(SELECT id FROM diseases WHERE code='hypertension'),0.60,60,false),
((SELECT id FROM symptoms WHERE code='breathless'),(SELECT id FROM diseases WHERE code='hypertension'),0.50,50,false);

-- ============================================================
-- FACTEURS DE RISQUE
-- ============================================================
INSERT INTO risk_factors (disease_id,factor_type,description_fr,boost_pct) VALUES
((SELECT id FROM diseases WHERE code='malaria'),      'age_child',  'Enfants < 5 ans : risque accru',20),
((SELECT id FROM diseases WHERE code='malaria'),      'pregnancy',  'Femmes enceintes : risque élevé',15),
((SELECT id FROM diseases WHERE code='malaria'),      'sickle_cell','Drépanocytaires : crises fréquentes',25),
((SELECT id FROM diseases WHERE code='tuberculosis'), 'hiv',        'Immunodéprimés VIH+',30),
((SELECT id FROM diseases WHERE code='pneumonia'),    'age_child',  'Enfants < 5 ans',20),
((SELECT id FROM diseases WHERE code='pneumonia'),    'age_elderly','Personnes âgées > 65 ans',20),
((SELECT id FROM diseases WHERE code='uti'),          'pregnancy',  'Femmes enceintes',15),
((SELECT id FROM diseases WHERE code='diabetes'),     'age_elderly','Risque accru après 45 ans',10),
((SELECT id FROM diseases WHERE code='hypertension'), 'age_elderly','Prévalence croissante avec l''âge',15);

-- ============================================================
-- TRAITEMENTS DE 1ÈRE INTENTION
-- ============================================================
INSERT INTO treatments (disease_id,drug_name,dosage_fr,duration_days,route,notes_fr) VALUES
((SELECT id FROM diseases WHERE code='malaria'),
 'Artéméther-Luméfantrine (Coartem)',
 'Adulte: 4 cp à J0 matin, J0 soir, J1, J2, J3. Enfant: selon poids.',
 3,'oral',
 'Prendre avec de la nourriture ou du lait. Première intention au Cameroun.'),
((SELECT id FROM diseases WHERE code='malaria'),
 'Artésunate injectable',
 'Paludisme grave: 2.4 mg/kg à H0, H12, H24, puis toutes les 24h.',
 NULL,'iv',
 'Réservé aux formes graves, milieu hospitalier.'),
((SELECT id FROM diseases WHERE code='typhoid'),
 'Ceftriaxone',
 '50-100 mg/kg/j IV pendant 10-14 jours.',
 14,'iv',
 'Alternative: Azithromycine 500mg/j pendant 7 jours.'),
((SELECT id FROM diseases WHERE code='cholera'),
 'Réhydratation orale (SRO)',
 'Solution SRO: boire abondamment. Adulte: 3L/h les 4 premières heures.',
 NULL,'oral',
 'PRIORITÉ ABSOLUE. Doxycycline 300mg dose unique en complément.'),
((SELECT id FROM diseases WHERE code='tuberculosis'),
 'RHZE (Rifampicine + Isoniazide + Pyrazinamide + Éthambutol)',
 'Phase intensive 2 mois RHZE, phase continuation 4 mois RH.',
 180,'oral',
 'Traitement DOTS obligatoire. Ne pas interrompre.'),
((SELECT id FROM diseases WHERE code='pneumonia'),
 'Amoxicilline-Acide clavulanique',
 'Adulte: 1g/125mg x2/j. Enfant: 45mg/kg/j en 2 prises.',
 7,'oral',
 'Si allergie pénicilline: Azithromycine 500mg J1 puis 250mg J2-J5.'),
((SELECT id FROM diseases WHERE code='uti'),
 'Cotrimoxazole (Bactrim)',
 'Adulte: 1cp forte (160/800mg) x2/j.',
 7,'oral',
 'Vérifier résistance locale. Alternative: Nitrofurantoïne 100mg x2/j.');

-- ============================================================
-- SIGNES D'ALARME
-- ============================================================
INSERT INTO warning_signs (disease_id,sign_fr,is_critical) VALUES
((SELECT id FROM diseases WHERE code='malaria'),       'Convulsions ou perte de conscience',true),
((SELECT id FROM diseases WHERE code='malaria'),       'Vomissements répétés (impossibilité de garder le traitement)',true),
((SELECT id FROM diseases WHERE code='malaria'),       'Forte fièvre > 40°C persistante',false),
((SELECT id FROM diseases WHERE code='malaria'),       'Jaunisse (yeux jaunes)',true),
((SELECT id FROM diseases WHERE code='cholera'),       'Diarrhée aqueuse en jet très abondante',true),
((SELECT id FROM diseases WHERE code='cholera'),       'Déshydratation sévère: yeux enfoncés, peau qui se plisse',true),
((SELECT id FROM diseases WHERE code='meningitis'),    'Raideur de nuque + fièvre = URGENCE',true),
((SELECT id FROM diseases WHERE code='meningitis'),    'Taches rouges ne disparaissant pas à la pression',true),
((SELECT id FROM diseases WHERE code='pneumonia'),     'Fréquence respiratoire > 30/min',true),
((SELECT id FROM diseases WHERE code='pneumonia'),     'Lèvres ou ongles bleutés (cyanose)',true),
((SELECT id FROM diseases WHERE code='dengue'),        'Saignements du nez, gencives ou selles noires',true),
((SELECT id FROM diseases WHERE code='dengue'),        'Douleurs abdominales intenses',false);

-- ============================================================
-- ADMIN PAR DÉFAUT
-- ============================================================
INSERT INTO users (email,username,password_hash,first_name,last_name,role) VALUES
('admin@medibot.cm','admin',
 '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW',
 'Admin','MédiBot','admin');
-- Mot de passe: admin123 (hashé avec bcrypt)
