# Snoop Gallery

Galeria de fotos e vídeos para Android com visual **Snoop** (vidro fosco, detalhes em roxo) e **Modo Privativo** com cadeado.

Baseada no [Aves](https://github.com/deckerst/aves) — © Thibault Deckers, licença **BSD-3-Clause** (ver `app/LICENSE`).
Este projeto mantém os avisos de copyright originais; não é afiliado nem endossado pelo autor do Aves.

## Recursos

- Grade de fotos/vídeos por mês, dia, álbum, pasta, nome ou avaliação
- Visualizador com zoom, vídeo (media_kit/libmpv: MP4, MKV, WebM, AVI, TS, FLV, etc.)
- Interface com efeito **glass** nas barras, filtros e diálogos
- **Modo Privativo**: um toque no cadeado da barra superior entra em tela cheia, cobre o app inteiro, esconde as barras do sistema e bloqueia prints/gravações (FLAG_SECURE); o mesmo toque abre o desbloqueio por biometria, senha do celular ou senha própria do Snoop
- **Ícone e nome do app**: nove opções de ícone/nome que começam com G (Gallery Snoop, Gallery, Gallery SNP, Gallery Glass, Gallery Rose, Gallery Neon, Gallery Lime, Gallery Gold e Snoop Gallery), com o nome traduzido para o idioma escolhido no app
- Colagem, molduras em foto única, figurinhas, frases livres e editor de vídeo
- Sem Firebase/Crashlytics, sem telemetria

## Build

```powershell
$env:JAVA_HOME='E:\tools\jdk-21'
$env:ANDROID_HOME='E:\tools\android-sdk'
cd app
flutter pub get
flutter build apk --release --flavor libre --target lib/main_libre.dart
```

O APK sai em `app/build/app/outputs/flutter-apk/`.

Todas as dependências que o Aves busca do GitHub já estão copiadas em `app/third_party/` e declaradas como `path`. O build não depende de nenhum repositório de terceiros.

### Assinatura

O build de release usa `android/key.properties` + `android/app/snoop-release.jks` (ambos **fora do repositório**).
Guarde o `.jks` e a senha: sem eles não é possível atualizar o app instalado (o Android recusa APK com outra chave).

## Estrutura

| Caminho | O que é |
| --- | --- |
| `app/` | projeto Flutter (fork do Aves) |
| `app/lib/widgets/snoop/` | componentes da identidade Snoop (glass, cadeado, ajustes do Modo Privativo) |
| `app/lib/services/snoop_lock_*.dart` | controle do Modo Privativo |
| `app/android/app/src/main/kotlin/.../SnoopLockHandler.kt` | screen pinning + credencial do aparelho |
| `assets/branding/` | logo, ícone e imagem do app |

## Privacidade

O app não envia dados para servidores. Tudo roda no aparelho.

## Licença

BSD-3-Clause, herdada do Aves. Veja `app/LICENSE`.
