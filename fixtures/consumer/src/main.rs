use arrow_array::Int64Array;
use bedrock_bio as bb;

fn main() -> Result<(), bb::Error> {
    let sql = "SELECT id FROM open.example.genes WHERE taxon_id = 9606 ORDER BY id LIMIT 5";
    let rows = bb::query(sql)?;
    assert_eq!(rows.schema.field(0).name(), "id");
    for batch in rows {
        let batch = batch?;
        let ids = batch
            .column(0)
            .as_any()
            .downcast_ref::<Int64Array>()
            .unwrap();
        for id in ids {
            println!("{}", id.unwrap());
        }
    }
    let bb::Context::Table { details, .. } = bb::context(Some("open.example.genes"))? else {
        panic!("expected table context");
    };
    assert_eq!(details["grain"], "One gene");
    Ok(())
}
