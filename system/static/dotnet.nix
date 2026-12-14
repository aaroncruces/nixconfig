# Shared .NET 8 and ODBC client stack for a legacy SQL Server connection.
# The driver registration and OpenSSL profile are generated under /etc.
{ config, pkgs, lib, ... }:

let
  # Compose the linker search path from the unixODBC, FreeTDS, and OpenSSL
  # store paths so dynamically loaded client libraries can resolve them.
  odbcLibraryPath = lib.makeLibraryPath [
    pkgs.unixODBC
    pkgs.freetds
    pkgs.openssl
  ];
in
{
  environment.systemPackages = with pkgs; [
    dotnet-sdk_8
    unixODBC
    freetds
    openssl
  ];

  # These environment overrides apply to processes using the system session
  # environment, including unrelated clients that honor OPENSSL_CONF.
  environment.variables = {
    LD_LIBRARY_PATH = odbcLibraryPath;
    ODBCSYSINI = "/etc";
    OPENSSL_CONF = "/etc/ssl/openssl-sqlserver2012.cnf";
  };

  # Register the named FreeTDS driver for unixODBC. Connection endpoints and
  # credentials are supplied by the application or a separate DSN.
  environment.etc."odbcinst.ini".text = ''
    [FreeTDS]
    Description=FreeTDS ODBC driver for SQL Server
    Driver=${pkgs.freetds}/lib/libtdsodbc.so
    Setup=${pkgs.freetds}/lib/libtdsS.so
    UsageCount=1
  '';

  # Compatibility profile for legacy SQL Server TLS. This permits TLS 1.0 and
  # lowers the cipher security level for clients that load the profile.
  environment.etc."ssl/openssl-sqlserver2012.cnf".text = ''
    openssl_conf = openssl_init

    [openssl_init]
    ssl_conf = ssl_sect

    [ssl_sect]
    system_default = system_default_sect

    [system_default_sect]
    MinProtocol = TLSv1
    CipherString = DEFAULT@SECLEVEL=1
  '';
}
