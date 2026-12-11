# Cambios

## 1.4.1
- Ejemplos de la ayuda con dominios genericos.
- `NXSUB_BRAND` permite cambiar u ocultar el texto de marca del banner.

## 1.4.0
- Puerto sugerido que no esta escuchando ni en ningun `.conf` (incluye sitios deshabilitados).
- Revision de conflictos automatica (puerto, `server_name`) al abrir la vista previa.
- Aviso en modal si el puerto ya esta en uso, con opcion de continuar.
- Espaciado entre iconos y texto en los mensajes.
- CLI: `new` rechaza puertos ocupados (codigo 3) salvo `--allow-port-conflict`; `--no-conflicts` desactiva la lectura de otros `.conf`.

## 1.3.0
- Logo en bloques mas grueso y wordmark NXSUB mas legible.

## 1.2.0
- Logo ASCII y tema de colores.

## 1.1.0
- `error_log` sin nivel; `client_max_body_size` solo si se indica.
- No toca otros archivos: respaldos fuera de `/etc/nginx`, lectura con `O_NOATIME`, sin archivos temporales.

## 1.0.0
- Primera version: plantillas api / front / estatico, deteccion de certificados, adopcion de archivos manuales, rollback si falla `nginx -t`.
