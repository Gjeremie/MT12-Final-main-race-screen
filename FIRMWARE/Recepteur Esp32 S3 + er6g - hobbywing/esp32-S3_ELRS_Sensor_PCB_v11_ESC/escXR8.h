// ===================  PROGRAMMATION ESC Hobbywing XR8 Plus G2S  ===================
// Fichier inclus par le .ino : toute la partie "reglage ESC" est ici.
// La tache ESC (coeur 1) ne prend l'UART0 que pendant le mode reglage ; la loop() continue
// d'envoyer la telemetrie aux memes cadences.
//   CH6  : pilotage / reglage + reglage selectionne   (envoye par la page Lua 0-M73)
//   CH12 : valeur a ecrire
//   retour (toujours de 0 a 99) :
//     0 a 54  : valeur d'un reglage        55 : "valeur hors plage CH12, la suite arrive"
//     60 a 89 : numero du reglage (60 = 1A ... 89 = 5D)
//     90 a 98 : etat de l'ESC (98 = pret a recevoir un preset)

#include "driver/gpio.h"
#include "soc/gpio_struct.h"

#define PIN_ESC_RX 7   // D8  : relie au fil data de l'ESC (direct ou 1 kOhm)
#define PIN_ESC_TX 9   // D10 : relie au fil data de l'ESC via 800 Ohm a 1 kOhm

// codes CH6 (une des 64 positions)
#define CH6_PILOTAGE 12
#define CH6_REGLAGE  16
#define CH6_VUE      18   // 18 a 47 : reglage 1 a 30
#define CH6_VALIDE   52
#define CH6_SEPARE   56   // preset : debut et separation entre deux valeurs
#define CH6_APPLIQUE 60   // preset : ecrire les valeurs recues

// valeurs speciales de "retour"
#define ETAT_LECTURE      90
#define ETAT_ECRITURE     91
#define ETAT_ECRIT_OK     92
#define ETAT_ECHEC_LECT   93
#define ETAT_ECHEC_ECR    94
#define ETAT_MOTEUR       95
#define ETAT_RETOUR       96
#define ETAT_ECHEC_RETOUR 97
#define ETAT_COLLECTE     98
#define RET_HORS_PLAGE    55
#define RET_NUMERO        60

struct Trame { uint8_t cmd, len; uint16_t idx; const uint8_t* d; bool courte; };

// --- echanges loop() <-> tache ESC ---
volatile bool modeProg = false;       // vrai : pas de telemetrie ESC, on garde les valeurs
volatile bool escPrend = false;       // la tache ESC demande l'UART0
volatile bool escCede = false;        // la loop() a laisse l'UART0
volatile bool escSession = false;     // l'ESC est en mode programmation
volatile uint32_t escFin = 0;         // fin du dernier echange avec l'ESC
volatile bool escVeutReglage = false; // demande de la telecommande
volatile bool escEssai = false;       // une entree en reglage a deja ete tentee
volatile bool escMoteurTourne = false;
volatile bool escEcrire = false;      // ecriture demandee
volatile int  escNouv[30];            // nouvelles valeurs (-1 = inchange)
volatile bool escCollecte = false;    // reception d'un preset en cours
volatile int  escDernier = -1;        // dernier reglage recu du preset
volatile int  escDernierCode = 0;
volatile int  escStatut = 0;          // etat a envoyer (0 = aucun)
volatile uint32_t escStatutFin = 0;   // 0 = permanent
volatile bool escValeursOk = false;   // les reglages ont ete lus
volatile int  escProchain = 0;        // prochain reglage a transmettre
volatile bool escDoublePage = false;  // renvoyer les 5 premiers reglages au debut

static uint8_t donnees[320 * 16];     // menu et valeurs envoyes par l'ESC
static uint8_t tampon[128];
static size_t nTampon = 0;

void escStatutRegle(int code, uint32_t dureeMs = 0) {
  escStatutFin = dureeMs ? millis() + dureeMs : 0;
  escStatut = code;
}

// ---------------- PROTOCOLE ----------------
uint16_t crcX(const uint8_t* d, size_t n) {
  uint16_t c = 0;
  for (size_t i = 0; i < n; i++) {
    c ^= (uint16_t)d[i] << 8;
    for (int b = 0; b < 8; b++) c = (c & 0x8000) ? (c << 1) ^ 0x1021 : (c << 1);
  }
  return c;
}

void videUart() {
  while (Hobbywing.available()) Hobbywing.read();
  nTampon = 0;
}

void envoie(const uint8_t* d, size_t n) {
  Hobbywing.write(d, n);
  Hobbywing.flush();
}

// Attend une trame valide : A5 cmd ~cmd 5A  ou  A5 cmd len idxL idxH data crcL crcH 5A
bool recoit(Trame& t, uint32_t delaiMs) {
  static uint8_t trame[32];
  uint32_t t0 = millis();
  while (millis() - t0 < delaiMs) {
    while (Hobbywing.available() && nTampon < sizeof(tampon)) tampon[nTampon++] = Hobbywing.read();
    size_t jete = 0;
    while (jete < nTampon) {
      uint8_t* p = tampon + jete;
      size_t reste = nTampon - jete;
      if (p[0] != 0xA5) { jete++; continue; }
      if (reste < 4) break;
      bool courte = (p[2] == (uint8_t)~p[1]) && p[3] == 0x5A;
      size_t total = courte ? 4 : (size_t)p[2] + 8;
      if (!courte && p[2] > 16) { jete++; continue; }
      if (reste < total) break;
      if (!courte) {
        uint16_t c = crcX(p, total - 3);
        if (p[total - 1] != 0x5A || p[total - 3] != (c & 0xFF) || p[total - 2] != (c >> 8)) { jete++; continue; }
      }
      memcpy(trame, p, total);
      nTampon -= jete + total;
      memmove(tampon, p + total, nTampon);
      t.cmd = trame[1];
      t.courte = courte;
      t.len = courte ? 0 : trame[2];
      t.idx = courte ? 0 : (trame[3] | (trame[4] << 8));
      t.d = trame + 5;
      return true;
    }
    nTampon -= jete;
    memmove(tampon, tampon + jete, nTampon);
    delay(1);
  }
  return false;
}

const uint8_t PING[]     = {0xA5, 0x00, 0xFF, 0x5A};
const uint8_t ACK[]      = {0xA5, 0x02, 0xFD, 0x5A};
const uint8_t DEM_INFO[] = {0xA5, 0x07, 0x00, 0x00, 0x00, 0x1E, 0x58, 0x5A};
const uint8_t DEM_MENU[] = {0xA5, 0x09, 0x01, 0x00, 0x00, 0xFF, 0x11, 0x62, 0x5A};
const uint8_t POLL115[]  = {0x01, 0xFD, 0x03, 0x03, 0x2C, 0x24, 0x00, 0x01, 0x60, 0x60};

bool ping() {
  Trame t;
  envoie(PING, sizeof(PING));
  uint32_t t0 = millis();
  while (millis() - t0 < 150) {
    if (!recoit(t, 20) || !t.courte) continue;
    if (t.cmd == 0x01) return true;              // reponse de l'ESC
  }
  return false;
}

// Meme sequence que la box : ping, puis quelques "poll" a 115200.
bool connexion(uint32_t delaiMs = 15000) {
  Hobbywing.updateBaudRate(19200);
  videUart();
  uint32_t debut = millis();
  while (millis() - debut < delaiMs) {
    if (ping() || ping()) return true;
    Hobbywing.updateBaudRate(115200);
    videUart();
    for (int i = 0; i < 4; i++) { envoie(POLL115, sizeof(POLL115)); delay(150); videUart(); }
    Hobbywing.updateBaudRate(19200);
    videUart();
  }
  return false;
}

// Envoie une demande puis recoit les blocs (chacun acquitte) jusqu'a la trame de fin
bool telecharge(const uint8_t* dem, size_t nDem, uint8_t* dest, size_t maxBlocs) {
  uint8_t cmd = dem[1];
  Trame t;
  size_t recus = 0;
  for (int essai = 0; essai < 20 && !recus; essai++) {
    envoie(dem, nDem);
    uint32_t t0 = millis();
    while (millis() - t0 < 150) {
      if (!recoit(t, 20) || t.courte || t.cmd != cmd) continue;
      if (t.len == 16 && t.idx == 0) { memcpy(dest, t.d, 16); recus = 1; delay(1); envoie(ACK, 4); break; }
    }
  }
  if (!recus) return false;
  while (recoit(t, 1000)) {
    if (t.courte || t.cmd != cmd) continue;          // notre propre ACK (echo)
    if (t.len == 16 && t.idx < maxBlocs) {
      memcpy(dest + t.idx * 16, t.d, 16);
      if (t.idx == recus) recus++;
      delay(1);
      envoie(ACK, 4);
    } else if (t.len == 0 && t.idx) {                // fin
      delay(1);
      envoie(ACK, 4);
      return recus == t.idx;
    }
  }
  return false;
}

// Lecture de la version puis de tous les reglages (environ 8 s)
bool lire() {
  static uint8_t info[4 * 16];
  if (!connexion(8000)) return false;
  escSession = true;
  if (!telecharge(DEM_INFO, sizeof(DEM_INFO), info, 4)) return false;
  delay(150);
  memset(donnees, 0, sizeof(donnees));
  return telecharge(DEM_MENU, sizeof(DEM_MENU), donnees, 320);
}

// Envoie A5 08 len idx data crc 5A et attend l'acquittement de l'ESC
bool envoieBloc(uint16_t idx, const uint8_t* d, uint8_t len) {
  uint8_t f[24] = {0xA5, 0x08, len, (uint8_t)(idx & 0xFF), (uint8_t)(idx >> 8)};
  if (len) memcpy(f + 5, d, len);
  uint16_t c = crcX(f, 5 + len);
  f[5 + len] = c & 0xFF;
  f[6 + len] = c >> 8;
  f[7 + len] = 0x5A;
  delay(3);
  videUart();                                   // seul un NOUVEL acquittement compte
  envoie(f, len + 8);
  Trame t;
  uint32_t t0 = millis();
  while (millis() - t0 < 2000)
    if (recoit(t, 20) && t.courte && t.cmd == 0x02) return true;
  return false;
}

// Le profil = 64 octets a partir de 0x30 (nom + reglages)
bool ecritProfil(const uint8_t* profil) {
  int reponses = 0;                             // comme la box : quelques pings avant
  for (int i = 0; i < 8; i++) {
    uint32_t t0 = millis();
    if (ping()) reponses++;
    while (millis() - t0 < 150) delay(1);
  }
  if (!reponses) return false;
  for (int k = 0; k < 4; k++)
    if (!envoieBloc(k, profil + 16 * k, 16)) return false;
  return envoieBloc(4, nullptr, 0);
}

// ---------------- RETOUR AU PILOTAGE (sans eteindre l'ESC) ----------------
const uint8_t VERS115[]  = {0xA5, 0x20, 0xDF, 0x5A};
const uint8_t POLL_OTA[] = {0x01, 0xFE, 0x04, 0x03, 0x2C, 0x24, 0x00, 0x01, 0x52, 0xD7};
const uint8_t QUITTE[]   = {0x01, 0xFE, 0x04, 0x06, 0x2B, 0x02, 0x55, 0x00, 0x80, 0xF8};

// Attend une suite d'octets precise (ignore l'echo et le reste)
bool attend(const uint8_t* motif, size_t n, uint32_t delaiMs) {
  size_t k = 0;
  uint32_t t0 = millis();
  while (millis() - t0 < delaiMs) {
    while (Hobbywing.available()) {
      uint8_t c = Hobbywing.read();
      if (c == motif[k]) k++;
      else k = (c == motif[0]) ? 1 : 0;
      if (k == n) return true;
    }
    delay(1);
  }
  return false;
}

bool retourPilotage() {
  static const uint8_t REP_POLL[]   = {0xFE, 0x01, 0x00, 0x03, 0x2C, 0x24};
  static const uint8_t REP_QUITTE[] = {0xFE, 0x01, 0x00, 0x06, 0x2B, 0x02, 0x55, 0x00, 0xC1, 0x77};
  static const uint8_t TELEM[]      = {0xFE, 0x01, 0x00, 0x03, 0x30, 0x5C};
  if (!connexion()) return false;
  for (int i = 0; i < 2; i++) { envoie(VERS115, sizeof(VERS115)); delay(40); }
  Hobbywing.updateBaudRate(115200);
  videUart();
  bool ok = false;
  for (int i = 0; i < 30 && !ok; i++) {
    envoie(POLL_OTA, sizeof(POLL_OTA));
    ok = attend(REP_POLL, sizeof(REP_POLL), 40);
  }
  if (!ok) return false;
  ok = false;
  for (int i = 0; i < 3 && !ok; i++) {
    delay(20);
    envoie(QUITTE, sizeof(QUITTE));
    ok = attend(REP_QUITTE, sizeof(REP_QUITTE), 100);
  }
  return ok && attend(TELEM, sizeof(TELEM), 5000);   // reprise observee apres ~2,4 s
}

// ---------------- TACHE ESC ----------------
const uint8_t MINI[30] = {0,0,0,0,0, 0,0,0,0,0, 1,0,0,0,0, 0,0,0,0,0, 0,0,1,0,0, 0,0,0,0,0};
const uint8_t MAXI[30] = {2,3,5,79,1, 1,24,1,1,1, 30,1,2,14,15, 7,30,13,6,100, 100,51,20,1,5, 48,48,15,10,10};

void prendUart() {
  escCede = false;
  escPrend = true;
  while (!escCede) delay(1);
}

void rendUart() {
  Hobbywing.updateBaudRate(115200);      // reglage de la telemetrie
  videUart();
  escFin = millis();
  escPrend = false;
}

// profil actuel + nouvelles valeurs ; retourne le 1er reglage qui change (-1 = aucun)
int construitProfil(uint8_t* profil) {
  int premier = -1;
  memcpy(profil, donnees + 0x30, 64);
  for (int i = 0; i < 30; i++) {
    int v = escNouv[i];
    if (v < MINI[i] || v > MAXI[i] || profil[16 + i] == v) continue;
    profil[16 + i] = v;
    if (premier < 0) premier = i;
  }
  return premier;
}

void escTask(void *pvParameters) {
  for (;;) {
    delay(10);

    // ----- entree en mode reglage -----
    if (escVeutReglage && !escValeursOk && !escEssai) {
      escEssai = true;                       // un seul essai par demande
      if (escMoteurTourne) { escStatutRegle(ETAT_MOTEUR); continue; }
      escStatutRegle(ETAT_LECTURE);
      prendUart();
      bool lu = false;
      for (int essai = 0; essai < 3 && !lu && escVeutReglage; essai++) {   // 3 essais avant "ECHEC lect"
        if (essai) { delay(1000); videUart(); }
        lu = lire();
      }
      if (lu) {
        escProchain = 0;
        escDoublePage = true;              // 1ere page envoyee deux fois
        escValeursOk = true;
        escStatutRegle(0);
      } else {
        escStatutRegle(ETAT_ECHEC_LECT);
        if (!escSession) rendUart();         // jamais connecte : retour a l'ecoute
      }
    }

    // ----- ecriture d'un reglage ou d'un preset -----
    else if (escEcrire) {
      if (escVeutReglage && escValeursOk) {
        uint8_t profil[64];
        int premier = construitProfil(profil);
        bool ok = true;
        if (premier >= 0) {
          escStatutRegle(ETAT_ECRITURE);
          Hobbywing.updateBaudRate(19200);
          ok = ecritProfil(profil);
          if (!ok) {                         // nouvel essai apres une lecture fraiche
            if (lire()) {
              construitProfil(profil);
              ok = ecritProfil(profil);
            } else escValeursOk = false;     // repasser par "pilotage" pour relire
          }
          if (ok) memcpy(donnees + 0x30, profil, 64);
        }
        escProchain = premier < 0 ? 0 : premier;   // renvoyer d'abord ce reglage
        escStatutRegle(ok ? ETAT_ECRIT_OK : ETAT_ECHEC_ECR, ok ? 1500 : (escValeursOk ? 5000 : 0));
      }
      escEcrire = false;
    }

    // ----- retour au pilotage -----
    else if (!escVeutReglage && (escSession || escStatut == ETAT_MOTEUR || escStatut == ETAT_ECHEC_LECT)) {
      escValeursOk = false;
      if (escSession) {
        escStatutRegle(ETAT_RETOUR);
        bool ok = retourPilotage();
        escSession = false;
        rendUart();
        if (ok) escStatutRegle(0);
        else escStatutRegle(ETAT_ECHEC_RETOUR, 10000);
      } else escStatutRegle(0);
    }
  }
}

// ---------------- APPELE PAR LA loop() ----------------
// Debut du mode reglage : courant et RPM a 0, le reste est conserve
void entreeProg() {
  modeProg = true;
  courant = 0;
  rpm = 0;
  MOYcourant.clear(); MOYcourant.add(0);
  MOYrpm.clear();     MOYrpm.add(0);
}

// Position (0 a 63) d'une voie ELRS en mode Wide (64 ou 128 positions)
int position64(int us) {
  return ((us - 1000) * 127 + 500) / 1000 / 2;
}

// code CH12 -> valeur du reglage (-1 = non autorise)
int valeurDepuisCode(int num, int code) {
  if (num == 3)  return code < 2 ? code : (code + 25 <= 79 ? code + 25 : -1);  // 1D : 10.0 a 20.4 V
  if (num == 19) return code <= 50 ? code : -1;                                // 3A : 0 a 50 %
  if (num == 20) return code <= 50 ? code + 50 : -1;                           // 3B : 50 a 100 %
  return code;
}

// Toutes les 25 ms : lit CH6 / CH12 et n'agit que s'ils sont stables depuis 300 ms
void escRadio(int ch6_us, int ch12_us, bool liaison) {
  static int c6 = -1, c12 = -1, avant = -1;
  static uint32_t depuis = 0;
  escMoteurTourne = !modeProg && rpm > 0;
  if (!liaison) { c6 = -1; return; }
  int n6 = position64(ch6_us), n12 = position64(ch12_us);
  if (n6 != c6 || n12 != c12) { c6 = n6; c12 = n12; depuis = millis(); return; }
  if (millis() - depuis < 300) return;

  if (c6 == CH6_PILOTAGE) {
    escVeutReglage = false;
    escEssai = false;
    escCollecte = false;
  } else if (c6 == CH6_REGLAGE && avant == CH6_PILOTAGE) {
    // entree en reglage UNIQUEMENT sur le passage pilotage -> reglage de la page 0-M73
    // (un CH6 au neutre, un autre modele ou un interrupteur ne peuvent pas la declencher)
    escVeutReglage = true;
  } else if (c6 == CH6_REGLAGE) {
    escCollecte = false;                  // preset abandonne ou termine
  } else if (c6 == CH6_SEPARE) {
    if (!escCollecte && escVeutReglage && escValeursOk && !escEcrire) {
      for (int i = 0; i < 30; i++) escNouv[i] = -1;
      escDernier = -1;
      escCollecte = true;
    }
  } else if (escCollecte && c6 >= CH6_VUE && c6 < CH6_VUE + 30) {
    if (avant != CH6_SEPARE) { avant = c6; return; }   // une seule prise par valeur : jamais d'ecrasement
    int num = c6 - CH6_VUE;               // une valeur du preset
    int val = valeurDepuisCode(num, c12);
    if (val >= 0) {
      escNouv[num] = val;
      escDernierCode = c12;
      escDernier = num;
    }
  } else if (c6 == CH6_APPLIQUE) {
    if (escCollecte) {
      escCollecte = false;
      escEcrire = true;
    }
  } else if (c6 == CH6_VALIDE && avant >= CH6_VUE && avant < CH6_VUE + 30) {
    int num = avant - CH6_VUE;
    int val = valeurDepuisCode(num, c12);
    if (val >= 0 && escValeursOk && !escEcrire) {
      for (int i = 0; i < 30; i++) escNouv[i] = -1;
      escNouv[num] = val;
      escEcrire = true;
    }
  }
  avant = c6;                             // une seule ecriture par validation
}

// valeur du reglage -> 1 ou 3 symboles (0 a 55) pour "retour"
int symbolesValeur(int num, int v, uint8_t* s) {
  if (num == 3) {                                   // 1D
    if (v < 2)   { s[0] = v;      return 1; }
    if (v >= 27) { s[0] = v - 25; return 1; }       // 10.0 a 20.4 V
  } else if (num == 19) {                           // 3A
    if (v > 50)  { s[0] = s[2] = RET_HORS_PLAGE; s[1] = v - 51; return 3; }
    s[0] = v; return 1;
  } else if (num == 20) {                           // 3B
    if (v >= 50) { s[0] = v - 50; return 1; }
  } else { s[0] = v; return 1; }
  s[0] = s[2] = RET_HORS_PLAGE; s[1] = v; return 3;        // 1D de 5.0 a 9.8 V, 3B sous 50 %
}

// Avant chaque envoi batterie : remplace "retour" pendant le reglage ESC
void escMajRetour(int &retour) {
  static int compteur = 0, num = 0, rang = 0, nb = 0;
  static uint8_t symb[4];
  if (escStatut && escStatutFin && (int32_t)(millis() - escStatutFin) > 0) escStatut = 0;
  if (escStatut) { retour = escStatut; compteur = 0; rang = nb = 0; return; }
  if (!escVeutReglage || !escValeursOk) return;          // pilotage : retour inchange
  if (escEcrire) { retour = ETAT_ECRITURE; return; }
  if (escCollecte) {                                     // preset : renvoi pour controle
    static int c = 0;
    c = (c + 1) % 4;
    retour = escDernier < 0 ? ETAT_COLLECTE : (c < 2 ? RET_NUMERO + escDernier : escDernierCode);
    compteur = 0; rang = nb = 0;
    return;
  }
  if (compteur == 0 && rang >= nb) {                     // reglage suivant
    num = escProchain;
    escProchain = (num + 1) % 30;
    if (escDoublePage && num == 5) { escDoublePage = false; escProchain = 0; }
    symb[0] = RET_NUMERO + num;
    nb = 1 + symbolesValeur(num, donnees[0x40 + num], symb + 1);
    rang = 0;
  }
  retour = symb[rang];
  if (++compteur >= 2) { compteur = 0; rang++; }         // chaque symbole est envoye 2 fois
}
