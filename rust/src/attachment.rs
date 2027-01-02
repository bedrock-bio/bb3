pub fn setup_sql() -> [String; 2] {
    let catalog = crate::OPEN_URL;
    let extensions = "LOAD httpfs; LOAD avro; LOAD iceberg;";
    let attach = format!(
        "SET GLOBAL enable_global_s3_configuration = false;
    CREATE TEMPORARY SECRET open_files (
        TYPE s3, SCOPE 's3://open/', ENDPOINT 'bedrock.bio',
        URL_STYLE 'vhost', USE_SSL true, REGION 'auto', KEY_ID '', SECRET ''
    );
    ATTACH 'open' AS open (
        TYPE iceberg, ENDPOINT '{catalog}',
        AUTHORIZATION_TYPE 'none', ACCESS_DELEGATION_MODE 'none', READ_ONLY
    );"
    );
    [extensions.to_string(), attach]
}

#[cfg(test)]
mod tests {
    use super::setup_sql;

    #[test]
    fn production_settings() {
        let [_, sql] = setup_sql();
        for value in [
            "SCOPE 's3://open/'",
            "ENDPOINT 'bedrock.bio'",
            "URL_STYLE 'vhost'",
            "USE_SSL true",
            "REGION 'auto'",
            "KEY_ID ''",
            "SECRET ''",
            "SET GLOBAL enable_global_s3_configuration = false",
            "ATTACH 'open' AS open",
            "ENDPOINT 'https://open.bedrock.bio'",
            "AUTHORIZATION_TYPE 'none'",
            "ACCESS_DELEGATION_MODE 'none'",
            "READ_ONLY",
        ] {
            assert!(sql.contains(value), "{value}");
        }
    }
}
