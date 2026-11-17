FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src
COPY nasduqBackend/pom.xml .
COPY nasduqBackend/src ./src
RUN mvn -B clean package -DskipTests

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

RUN addgroup -S app && adduser -S app -G app \
    && mkdir -p /app/logs \
    && chown -R app:app /app

COPY --from=build /nasduqBackend/src/target/rmrf-trader-app.jar app.jar

ENV GREETING_NAME="rm rf"
VOLUME /app/logs

USER app

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD pidof java || exit 1

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]