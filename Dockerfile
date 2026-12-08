# Plantilla de Dockerfile para backend Spring Boot (Maven, Java 17).
# Contrato con el servidor:
#   - La aplicacion escucha en el puerto 8080 (valor por defecto de Spring Boot).
#   - Expone /actuator/health (dependencia spring-boot-starter-actuator).
#   - Se ejecuta sin privilegios (usuario 10001).

# Etapa 1: compilar
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml ./
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q -DskipTests package
RUN ls target/*.jar

# Etapa 2: ejecutar sin privilegios
FROM eclipse-temurin:17-jre
RUN groupadd --system app && useradd --system --gid app --uid 10001 --no-create-home app
WORKDIR /app
COPY --from=build /app/target/*.jar /app/app.jar
# Si esta linea falla, la imagen base ya no trae curl: avisar al administrador.
RUN command -v curl > /dev/null
USER 10001
EXPOSE 8080
# El servidor usa este estado para decidir si la version nueva queda o se revierte.
# start-period alto: la JVM puede tardar hasta ~60 s en arrancar con 1 CPU.
HEALTHCHECK --interval=10s --timeout=3s --retries=5 --start-period=60s --start-interval=3s \
  CMD curl -fsS --max-time 2 http://127.0.0.1:8080/actuator/health > /dev/null || exit 1
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
