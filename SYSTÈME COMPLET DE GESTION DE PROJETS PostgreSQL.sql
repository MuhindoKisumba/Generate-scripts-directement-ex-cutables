/******************************************************************
        SYSTÈME COMPLET DE GESTION DE PROJETS
                PostgreSQL 15+
        Script unique directement exécutable
******************************************************************/

BEGIN;

/******************************************************************
                    SUPPRESSION DES OBJETS
******************************************************************/

DROP TRIGGER IF EXISTS trg_historique_tache ON taches;
DROP FUNCTION IF EXISTS fn_historique_tache();

DROP TABLE IF EXISTS historique_actions CASCADE;
DROP TABLE IF EXISTS commentaires CASCADE;
DROP TABLE IF EXISTS taches CASCADE;
DROP TABLE IF EXISTS projet_equipes CASCADE;
DROP TABLE IF EXISTS equipe_membres CASCADE;
DROP TABLE IF EXISTS equipes CASCADE;
DROP TABLE IF EXISTS projets CASCADE;
DROP TABLE IF EXISTS utilisateurs CASCADE;

/******************************************************************
                    TABLE UTILISATEURS
******************************************************************/

CREATE TABLE utilisateurs
(
    id_utilisateur      SERIAL PRIMARY KEY,
    nom                 VARCHAR(100) NOT NULL,
    prenom              VARCHAR(100),
    email               VARCHAR(150) UNIQUE NOT NULL,
    mot_de_passe        TEXT NOT NULL,
    role_utilisateur    VARCHAR(50) NOT NULL DEFAULT 'MEMBRE',

    actif               BOOLEAN DEFAULT TRUE,

    date_creation       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    date_modification   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/******************************************************************
                    TABLE PROJETS
******************************************************************/

CREATE TABLE projets
(
    id_projet           SERIAL PRIMARY KEY,

    code_projet         VARCHAR(50) UNIQUE NOT NULL,
    nom_projet          VARCHAR(200) NOT NULL,

    description         TEXT,

    budget              NUMERIC(18,2) DEFAULT 0,

    date_debut          DATE,
    date_fin_prevue     DATE,
    date_fin_reelle     DATE,

    statut              VARCHAR(30)
    CHECK
    (
        statut IN
        (
            'PLANIFICATION',
            'EN_COURS',
            'SUSPENDU',
            'TERMINE',
            'ANNULE'
        )
    )
    DEFAULT 'PLANIFICATION',

    responsable         INTEGER
    REFERENCES utilisateurs(id_utilisateur),

    date_creation       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    date_modification   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/******************************************************************
                    TABLE EQUIPES
******************************************************************/

CREATE TABLE equipes
(
    id_equipe           SERIAL PRIMARY KEY,

    nom_equipe          VARCHAR(150) NOT NULL,
    description         TEXT,

    date_creation       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/******************************************************************
                MEMBRES DES EQUIPES
******************************************************************/

CREATE TABLE equipe_membres
(
    id_affectation      SERIAL PRIMARY KEY,

    id_equipe           INTEGER NOT NULL
    REFERENCES equipes(id_equipe)
    ON DELETE CASCADE,

    id_utilisateur      INTEGER NOT NULL
    REFERENCES utilisateurs(id_utilisateur)
    ON DELETE CASCADE,

    date_affectation    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(id_equipe, id_utilisateur)
);

/******************************************************************
                ASSOCIATION PROJET / EQUIPE
******************************************************************/

CREATE TABLE projet_equipes
(
    id_projet_equipe    SERIAL PRIMARY KEY,

    id_projet           INTEGER NOT NULL
    REFERENCES projets(id_projet)
    ON DELETE CASCADE,

    id_equipe           INTEGER NOT NULL
    REFERENCES equipes(id_equipe)
    ON DELETE CASCADE,

    date_affectation    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/******************************************************************
                    TABLE TACHES
******************************************************************/

CREATE TABLE taches
(
    id_tache            SERIAL PRIMARY KEY,

    id_projet           INTEGER NOT NULL
    REFERENCES projets(id_projet)
    ON DELETE CASCADE,

    titre               VARCHAR(250) NOT NULL,
    description         TEXT,

    priorite            VARCHAR(20)
    CHECK
    (
        priorite IN
        (
            'FAIBLE',
            'NORMALE',
            'HAUTE',
            'CRITIQUE'
        )
    )
    DEFAULT 'NORMALE',

    statut              VARCHAR(30)
    CHECK
    (
        statut IN
        (
            'A_FAIRE',
            'EN_COURS',
            'EN_ATTENTE',
            'TERMINE'
        )
    )
    DEFAULT 'A_FAIRE',

    progression         INTEGER
    CHECK
    (
        progression BETWEEN 0 AND 100
    )
    DEFAULT 0,

    date_debut          DATE,
    date_fin_prevue     DATE,
    date_fin_reelle     DATE,

    assigne_a           INTEGER
    REFERENCES utilisateurs(id_utilisateur),

    date_creation       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    date_modification   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/******************************************************************
                    COMMENTAIRES
******************************************************************/

CREATE TABLE commentaires
(
    id_commentaire      SERIAL PRIMARY KEY,

    id_tache            INTEGER NOT NULL
    REFERENCES taches(id_tache)
    ON DELETE CASCADE,

    auteur              INTEGER NOT NULL
    REFERENCES utilisateurs(id_utilisateur),

    commentaire         TEXT NOT NULL,

    date_creation       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/******************************************************************
                    HISTORIQUE
******************************************************************/

CREATE TABLE historique_actions
(
    id_historique       SERIAL PRIMARY KEY,

    utilisateur         INTEGER
    REFERENCES utilisateurs(id_utilisateur),

    action_effectuee    TEXT NOT NULL,

    date_action         TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/******************************************************************
                    INDEX DE PERFORMANCE
******************************************************************/

CREATE INDEX idx_projets_statut
ON projets(statut);

CREATE INDEX idx_taches_statut
ON taches(statut);

CREATE INDEX idx_taches_assigne
ON taches(assigne_a);

CREATE INDEX idx_taches_projet
ON taches(id_projet);

/******************************************************************
            FONCTION D'HISTORISATION AUTOMATIQUE
******************************************************************/

CREATE OR REPLACE FUNCTION fn_historique_tache()
RETURNS TRIGGER
LANGUAGE plpgsql
AS
$$
BEGIN

    INSERT INTO historique_actions
    (
        utilisateur,
        action_effectuee
    )
    VALUES
    (
        NEW.assigne_a,
        'Modification de la tâche : ' ||
        NEW.titre ||
        ' | Progression : ' ||
        NEW.progression ||
        '%'
    );

    RETURN NEW;

END;
$$;

/******************************************************************
                        TRIGGER
******************************************************************/

CREATE TRIGGER trg_historique_tache
AFTER UPDATE
ON taches
FOR EACH ROW
EXECUTE FUNCTION fn_historique_tache();

/******************************************************************
                    VUE DASHBOARD
******************************************************************/

CREATE OR REPLACE VIEW vue_dashboard AS
SELECT
    COUNT(DISTINCT p.id_projet) AS total_projets,

    COUNT(DISTINCT t.id_tache) AS total_taches,

    COUNT(
        DISTINCT CASE
            WHEN t.statut = 'TERMINE'
            THEN t.id_tache
        END
    ) AS taches_terminees,

    ROUND(
        COALESCE(
            AVG(t.progression),
            0
        ),
        2
    ) AS progression_moyenne
FROM projets p
LEFT JOIN taches t
ON p.id_projet = t.id_projet;

/******************************************************************
                    DONNEES DE TEST
******************************************************************/

INSERT INTO utilisateurs
(
    nom,
    prenom,
    email,
    mot_de_passe,
    role_utilisateur
)
VALUES
('Admin','Système','admin@projet.cd','admin123','ADMIN'),
('Jean','Kasereka','jean@projet.cd','123456','CHEF_PROJET'),
('Marie','Muleka','marie@projet.cd','123456','MEMBRE');

INSERT INTO equipes
(
    nom_equipe,
    description
)
VALUES
(
    'Développement',
    'Equipe de développement logiciel'
),
(
    'Infrastructure',
    'Equipe réseau et systèmes'
);

INSERT INTO equipe_membres
(
    id_equipe,
    id_utilisateur
)
VALUES
(1,2),
(1,3);

INSERT INTO projets
(
    code_projet,
    nom_projet,
    description,
    budget,
    date_debut,
    date_fin_prevue,
    statut,
    responsable
)
VALUES
(
    'PRJ-2026-001',
    'ERP Entreprise',
    'Développement d''un ERP complet',
    75000,
    CURRENT_DATE,
    CURRENT_DATE + INTERVAL '180 days',
    'EN_COURS',
    2
);

INSERT INTO projet_equipes
(
    id_projet,
    id_equipe
)
VALUES
(
    1,
    1
);

INSERT INTO taches
(
    id_projet,
    titre,
    description,
    priorite,
    statut,
    progression,
    assigne_a
)
VALUES
(
    1,
    'Conception Base de Données',
    'Création du schéma PostgreSQL',
    'CRITIQUE',
    'EN_COURS',
    60,
    2
),
(
    1,
    'Développement API',
    'Création des services REST',
    'HAUTE',
    'A_FAIRE',
    0,
    3
);

INSERT INTO commentaires
(
    id_tache,
    auteur,
    commentaire
)
VALUES
(
    1,
    2,
    'La modélisation est presque terminée.'
);

/******************************************************************
                REQUETES DE VERIFICATION
******************************************************************/

SELECT * FROM utilisateurs;
SELECT * FROM projets;
SELECT * FROM equipes;
SELECT * FROM taches;
SELECT * FROM vue_dashboard;

COMMIT;