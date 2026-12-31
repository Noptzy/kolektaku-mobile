use std::net::Ipv4Addr;
use std::path::PathBuf;
use std::sync::Arc;

use desktop::core_library::CoreLibrary;
use desktop::router::router;

const PORT: u16 = 4310;

fn folder(position: usize, fallback: &str) -> PathBuf {
    std::env::args()
        .nth(position)
        .map_or_else(|| PathBuf::from(fallback), PathBuf::from)
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let web = folder(1, "desktop/web");
    let data = folder(2, "desktop/data");
    std::fs::create_dir_all(&data)?;
    bridge::state::install(&data).await?;
    let listener = tokio::net::TcpListener::bind((Ipv4Addr::LOCALHOST, PORT)).await?;
    println!("Kolektaku desktop: http://localhost:{PORT}");
    axum::serve(listener, router(Arc::new(CoreLibrary), &web)).await?;
    Ok(())
}
