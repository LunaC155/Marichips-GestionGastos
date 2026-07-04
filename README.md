# Marichips - Gestión y Gastos (ERP/POS) 🥔📊

Aplicación móvil integral desarrollada en **Flutter** diseñada específicamente para la administración operativa, financiera y comercial del negocio "Marichips". Funciona como un sistema **ERP** (Enterprise Resource Planning) y **POS** (Point of Sale), centralizando todas las operaciones de la empresa en tiempo real gracias a su integración con **Firebase**.

## 🚀 Características Principales

*   🔐 **Autenticación Segura:** Sistema de Login integrado con Firebase Authentication para restringir el acceso solo a personal autorizado.
*   🛒 **Punto de Venta (POS):** Registro rápido de ventas, selección de productos y cálculo automático de totales.
*   📈 **Gestión de Ventas e Historial:** Monitoreo y registro detallado de las ventas diarias con historial consultable.
*   🏭 **Control de Producción y Reempaque:** Seguimiento exhaustivo de la producción de productos (chips) y los procesos de reempaque.
*   💸 **Administración de Gastos:** Registro y categorización de gastos operativos para mantener el control financiero.
*   👥 **Cartera de Clientes:** Base de datos de clientes para agilizar el proceso de ventas y cobranza.
*   💰 **Cálculo de Utilidades:** Módulo para el seguimiento y reparto de utilidades del negocio.

## 🛠️ Tecnologías y Herramientas

*   **Frontend:** [Flutter](https://flutter.dev/) (Dart) 💙
*   **Backend & Base de Datos:** [Firebase Firestore](https://firebase.google.com/docs/firestore) 🔥 (NoSQL en tiempo real)
*   **Autenticación:** Firebase Auth 🔐
*   **Gestión de Fechas/Monedas:** Paquete `intl` 📅

## 📂 Estructura del Proyecto

El código fuente principal se encuentra en la carpeta `/lib`:
*   `/screens`: Contiene todas las interfaces de usuario (Login, Home, Ventas, Gastos, Producción, Historiales, etc.).
*   `/models`: Contiene los modelos de datos de la lógica de negocio (`modelos_marichips.dart`).
*   `main.dart`: Punto de entrada de la aplicación.

## 🔒 Seguridad
*Nota:* Las claves de configuración y dependencias locales de Firebase y Android han sido omitidas de este repositorio mediante `.gitignore` por motivos de seguridad. 

---
*Desarrollado para optimizar los procesos internos de Marichips.*
