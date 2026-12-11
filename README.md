# nxsub

TUI y CLI para crear y mantener subdominios de **nginx como proxy inverso** (APIs, fronts con servidor y sitios estáticos) con una plantilla estándar, en vez de copiar y editar `.conf` a mano.

![nxsub](docs/screenshot.png)

- **Un solo archivo**, Python 3, **solo biblioteca estándar** (sin `pip install`).
- Plantillas para `api`, `front` (proxy, con página de mantenimiento opcional) y `static` (carpeta con `try_files`).
- Detecta el certificado de Let's Encrypt si ya existe y genera HTTPS con redirección; si no, genera solo HTTP para que corras `certbot` después.
- Sugiere un **puerto libre** (ni escuchando ni escrito en otro `.conf`) y **avisa de conflictos** de puerto o `server_name` antes de aplicar.
- Seguro por diseño: valida todo lo que escribe, hace respaldo, ejecuta `nginx -t` y **revierte** si falla.
- Puede **adoptar** un `.conf` hecho a mano (te muestra el diff antes de reemplazarlo).

Probado en Ubuntu 24.04 (nginx 1.24) con Python 3.11, 3.12 y 3.13. Debería funcionar en otras distros con nginx y Python 3.9+, pero no lo he probado.

## Instalación

Necesitas nginx instalado y permisos de root. `certbot` solo si quieres emitir certificados.

```bash
git clone https://github.com/Kevin-fxv/nxsub.git
cd nxsub
sudo ./install.sh
nxsub --version
```

Sin git, descargando solo el archivo:

```bash
curl -fsSLO https://raw.githubusercontent.com/Kevin-fxv/nxsub/main/nxsub
sudo install -m 0755 nxsub /usr/local/bin/nxsub
```

Para actualizar, repite lo mismo con la versión nueva (`git pull && sudo ./install.sh`). Para quitarlo: `sudo ./install.sh --uninstall` (no toca tus configs de nginx).

## Uso

### TUI

```bash
sudo nxsub
```

Menú principal: nuevo subdominio, sitios configurados (editar, habilitar/deshabilitar, eliminar), puertos en uso y siguiente libre, y probar configuración/recargar nginx.

Al crear un sitio llenas un formulario (dominio, tipo, puerto, opciones), ves la **vista previa** con los avisos de conflictos y el diff, y aplicas con `a`. Si eliges un puerto ocupado te pregunta si quieres continuar.

### CLI

```bash
# Ver qué generaría, sin escribir nada
nxsub new api.ejemplo.com --type api --port 3010 --dry-run

# Crear una API (el puerto se sugiere solo si no lo indicas)
sudo nxsub new api.ejemplo.com --type api --port 3010

# Front con servidor, con www y página de mantenimiento
sudo nxsub new app.ejemplo.com --type front --port 4000 --www --maintenance

# Sitio estático
sudo nxsub new docs.ejemplo.com --type static --root /var/www/docs

# Crear y emitir certificado con certbot
sudo nxsub new api.ejemplo.com --type api --port 3010 --cert

# Consultas
nxsub list
nxsub show api.ejemplo.com
nxsub ports
```

`nxsub new --help` muestra todas las opciones. Algunas útiles:

| Opción | Efecto |
|---|---|
| `--no-websocket` | Omite las cabeceras de upgrade |
| `--max-body 50m` | Escribe `client_max_body_size` (por defecto se hereda de `nginx.conf`) |
| `--no-perf-log` | Omite el log `api_performance` |
| `--ssl-cert` / `--ssl-key` | Certificado propio (no Let's Encrypt) |
| `--layout confd\|sites` | Fuerza `conf.d` o `sites-available` + symlink |
| `--allow-port-conflict` | Crea aunque el puerto esté en uso (sin esto sale con código 3) |
| `--no-conflicts` | No lee los demás `.conf` |

### Con certificados

1. Crea el sitio (queda en HTTP).
2. `sudo certbot certonly --nginx -d api.ejemplo.com` (o la forma que uses).
3. Vuelve a aplicar el sitio con `sudo nxsub`: detecta el certificado y genera el bloque HTTPS con redirección. También puedes usar `--cert` al crear.

## Qué escribe y qué no

- Escribe **solo el `.conf` del sitio** que creas o editas (más el symlink en `sites-enabled` si usas ese esquema).
- **No modifica ningún otro archivo** de configuración. Los respaldos y los sitios eliminados van a `/var/backups/nxsub/` (fuera de `/etc/nginx`), conservando los 10 más recientes.
- Para detectar conflictos y sugerir puertos **lee** los demás `.conf` en modo solo lectura (`O_NOATIME`, para no alterar la fecha de acceso). Si tienes monitoreo que reacciona incluso a lecturas, usa `NXSUB_CONFLICTS=0` o `--no-conflicts`.
- Cada sitio lleva en la cabecera un comentario `# nxsub: {...}` con sus parámetros; así se puede volver a editar y regenerar.

## Variables de entorno

| Variable | Efecto |
|---|---|
| `NXSUB_CONFLICTS=0` | No lee otros `.conf` (equivale a `--no-conflicts`) |
| `NXSUB_LOGO=lineas` | Logo de líneas en vez de bloques |
| `NXSUB_BRAND="texto"` | Cambia el texto bajo el wordmark (vacío lo oculta) |
| `NO_COLOR=1` | Sin colores |
| `NXSUB_ROOT=/ruta` | Modo simulado: trabaja sobre un árbol de prueba, sin ejecutar nginx ni certbot |

Para probar sin riesgo: `nxsub new ... --dry-run`, o un árbol de pruebas con `NXSUB_ROOT`.

## Qué genera

Ejemplo para `nxsub new api.ejemplo.com --type api --port 3010` sin certificado:

```nginx
server {
    listen 80;
    server_name api.ejemplo.com;

    access_log /var/log/nginx/api.ejemplo.com.log main;
    error_log  /var/log/nginx/api.ejemplo.com.error.log;
    access_log /var/log/nginx/api_performance.log api_performance;

    location / {
        proxy_pass http://127.0.0.1:3010;
        proxy_http_version 1.1;
        proxy_set_header Host              $host;
        proxy_set_header X-Real-IP         $remote_addr;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header Upgrade           $http_upgrade;
        proxy_set_header Connection        'upgrade';
        proxy_cache_bypass                 $http_upgrade;
    }
}
```

Si tu `nginx.conf` no define los `log_format` `main` o `api_performance`, nxsub usa `combined` y omite el log de rendimiento. Con certificado agrega el bloque 443 y la redirección 80 → 443.

## Limitaciones

- Está pensado para el patrón proxy inverso a un puerto local (o carpeta estática). Configuraciones muy personalizadas no se representan: si lo adoptas, revisa el diff.
- La validación final siempre es `nginx -t`; nxsub revierte si falla, pero revisa la vista previa antes de aplicar.
- Los textos de la interfaz están en español.

## Licencia

MIT. Consulta [LICENSE](LICENSE).
