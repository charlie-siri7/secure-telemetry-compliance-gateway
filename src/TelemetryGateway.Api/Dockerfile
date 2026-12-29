FROM mcr.microsoft.com/dotnet/sdk:11.0 AS build
WORKDIR /src

COPY src/TelemetryGateway.Api/TelemetryGateway.Api.csproj src/TelemetryGateway.Api/
RUN dotnet restore src/TelemetryGateway.Api/TelemetryGateway.Api.csproj

COPY . .
WORKDIR /src/src/TelemetryGateway.Api
RUN dotnet publish TelemetryGateway.Api.csproj -c Release -o /app/publish --no-restore


FROM mcr.microsoft.com/dotnet/aspnet:11.0 AS final
WORKDIR /app
COPY --from=build /app/publish .
EXPOSE 8080
ENTRYPOINT ["dotnet", "TelemetryGateway.Api.dll"]
