FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /src
COPY nasduqBackend/pom.xml .
COPY nasduqBackend/src ./src
RUN mvn -B clean package -DskipTests

FROM eclipse-temurin:25-jre-alpine
WORKDIR /app

RUN addgroup -S app && adduser -S app -G app \
    && mkdir -p /app/logs \
    && chown -R app:app /app

COPY --from=build /src/target/rmrf-trader-app.jar app.jar

VOLUME /app/logs

USER app

EXPOSE 8081
ENTRYPOINT ["java", "-jar", "app.jar"]