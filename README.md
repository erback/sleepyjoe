# Ärgel i datan

En blogg om hur vi kan minska vårt beroende på stora US-baserade digitala tjänster.

## Utvecklingsmiljö

Projektet använder [HydePHP](https://hydephp.com) 2.0 som static site generator.

**OBS: Vi använder Docker för att köra Hyde.** Detta säkerställer att alla har samma miljö och undviker PHP-versionsproblem.

### Starta utvecklingsservern

```bash
docker-compose up
```

Sajten finns sedan på http://localhost:8080

### Bygga sajten för produktion

```bash
docker-compose --profile tools run --rm build
```

### Skapa nytt blogginlägg

```bash
docker-compose run --rm hyde php hyde make:post
```

### Köra andra Hyde-kommandon

```bash
docker-compose run --rm hyde php hyde <kommando>
```

### Skapa ett alias (rekommenderat)

Lägg till detta i din `~/.zshrc` eller `~/.bashrc`:

```bash
alias hyde='docker-compose run --rm hyde php hyde'
```

Sedan kan du köra:

```bash
hyde make:post    # Skapa nytt blogginlägg
hyde build        # Bygga sajten
hyde list         # Lista alla kommandon
```

## Skapa nya blogginlägg

Blogginlägg läggs i `_posts/` med följande format:

```markdown
---
title: Titeln på inlägget
description: Kort beskrivning för SEO
category: Allmänt
date: 2026-02-03 10:00
author: argel
---

Innehållet här...
```

## Deployment till Scaleway

Sajten hostas på Scaleway Object Storage (S3-kompatibelt) med en anpassad domän från Scaleway Domains.

### Förutsättningar

- [Docker Desktop](https://www.docker.com/products/docker-desktop) installerat
- [AWS CLI](https://aws.amazon.com/cli/) installerat (`brew install awscli` på macOS)
- Ett [Scaleway-konto](https://console.scaleway.com)

### Steg 1: Skapa en bucket

1. Logga in på [Scaleway Console](https://console.scaleway.com)
2. Gå till **Object Storage** → **Buckets** → **Create bucket**
3. Välj region **Paris** (`par-1`)
4. Namnge bucketen `argel-i-datan` (måste matcha `BUCKET`-variabeln i `deploy.sh`)
5. Sätt synligheten till **Public**
6. Klicka **Create bucket**

**Aktivera statisk webbhosting:**

1. Öppna bucketen och gå till fliken **Website**
2. Aktivera **Static website**
3. Sätt **Index document** till `index.html`
4. Sätt **Error document** till `404.html`
5. Spara

Din sajt är nu nåbar via Scaleways standard-URL:
`https://argel-i-datan.s3-website.par-1.scaleway.com`

### Steg 2: Skapa API-nycklar

1. Gå till **IAM** → **API Keys** → **Generate an API key**
2. Ge nyckeln ett beskrivande namn, t.ex. `argel-deploy`
3. Välj ett projekt med rättigheter till Object Storage
4. Spara **Access Key ID** och **Secret Key** — Secret Key visas bara en gång

### Steg 3: Konfigurera AWS CLI

Lägg till Scaleway-profilen i `~/.aws/credentials`:

```ini
[scaleway]
aws_access_key_id = <din access key>
aws_secret_access_key = <din secret key>
```

Eller kör:

```bash
aws configure --profile scaleway
# Access Key ID: <din access key>
# Secret Access Key: <din secret key>
# Default region name: par-1
# Default output format: json
```

### Steg 4: Konfigurera .env

Uppdatera `SITE_URL` i `.env` (viktigt för att permalänkar och sitemap ska bli rätt):

```env
# Under uppbyggnad (använd bucket-URL):
SITE_URL="https://argel-i-datan.s3-website.par-1.scaleway.com"

# När domänen är kopplad (se nedan), byt till din domän:
# SITE_URL="https://www.din-domän.se"
```

### Steg 5: Deploya

```bash
./deploy.sh
```

Skriptet bygger sajten med Docker och synkar sedan allt till bucketen:
- HTML-filer: `Content-Type: text/html`, cache 1 timme
- Övriga filer (CSS, JS, bilder): cache 24 timmar
- Filer som tagits bort lokalt raderas även från bucketen

### Steg 6: Koppla din Scaleway-domän

Sajten nås med HTTPS via din anpassade domän genom att du lägger till en DNS-post och sätter upp Scaleway Edge Services för TLS-terminering.

#### 6a. Skapa en CNAME-post i Scaleway Domains

1. Gå till **Domains** → välj din domän → **DNS Zones**
2. Lägg till en ny post:
   - **Type:** `CNAME`
   - **Name:** `www` (eller valfri subdomän)
   - **Value:** `argel-i-datan.s3-website.par-1.scaleway.com.` (avslutande punkt ingår)
   - **TTL:** `3600`
3. Spara posten

> **OBS:** CNAME på rotdomänen (`@`) stöds inte av alla verktyg. Använd `www` och konfigurera en redirect från rotdomänen om det behövs.

#### 6b. Aktivera HTTPS med Scaleway Edge Services

En enkel CNAME till bucket-URL:en ger HTTP, inte HTTPS, för din anpassade domän. För HTTPS behöver du Scaleway Edge Services (inbyggd CDN + automatiskt Let's Encrypt-certifikat):

1. Gå till **Edge Services** → **Create pipeline**
2. Välj **Origin type: Object Storage bucket** och välj din bucket
3. Under **Custom domains**, lägg till din domän (t.ex. `www.din-domän.se`)
4. Scaleway skapar ett TLS-certifikat automatiskt
5. Du får ett Edge Services CNAME-värde — uppdatera DNS-posten från steg 6a till att peka på detta värde istället för bucket-URL:en

6. Uppdatera `.env` med din domän och kör om deploy:

```env
SITE_URL="https://www.din-domän.se"
```

```bash
./deploy.sh
```

### Uppdatera sajten

Kör bara deploy-skriptet igen efter ändringar:

```bash
./deploy.sh
```

## Projektstruktur

```
_posts/          # Blogginlägg (Markdown)
_pages/          # Statiska sidor (Blade eller Markdown)
_media/          # Bilder och assets
config/          # Hyde-konfiguration
_site/           # Genererad output (byggs automatiskt)
```

## Felsökning

### Hyde serve kraschar

Om `hyde serve` kraschar på grund av PHP-versionsproblem, använd Docker:

```bash
docker-compose up
```

### Broken pipe / Connection errors

Starta om Docker-containern:

```bash
docker-compose down
docker-compose up --build
```
