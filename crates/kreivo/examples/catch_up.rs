//! Bring a snapshot of Kreivo to the wall clock and save it as another, so
//! that a fork booted from the copy does not catch up again.
//!
//! ```sh
//! cargo run -p kreivo --all-features --release --example catch_up -- <snapshot> <copy>
//! ```
#![allow(
    clippy::print_stderr,
    reason = "a command-line tool reports to its user"
)]

use std::path::PathBuf;
use std::time::{Instant, SystemTime, UNIX_EPOCH};

type Outcome = Result<(), Box<dyn std::error::Error>>;

fn main() -> Outcome {
    let mut arguments = std::env::args_os().skip(1).map(PathBuf::from);
    let (Some(snapshot), Some(copy), None) = (arguments.next(), arguments.next(), arguments.next())
    else {
        return Err("usage: catch_up <snapshot> <copy>".into());
    };
    let runtime = tokio::runtime::Builder::new_current_thread()
        .enable_all()
        .build()?;
    runtime.block_on(async {
        let started = Instant::now();
        let chain = kreivo::Chain::connect(&format!("fork:{}", snapshot.display())).await?;
        let now = u64::try_from(SystemTime::now().duration_since(UNIX_EPOCH)?.as_millis())?;
        chain.mock().catch_up(now).await?;
        chain.mock().save(copy.clone()).await?;
        eprintln!(
            "{} caught up in {} s",
            copy.display(),
            started.elapsed().as_secs()
        );
        Ok(())
    })
}
