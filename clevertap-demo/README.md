# CleverTap source: try it without a CleverTap account

Companion to the CleverTap source connector (`connector-http-clevertap`). `mock_clevertap.py` is a small stand-in for CleverTap's Get Events API (cursor request, two pages of records, one "still in progress" reply, and a 401 for wrong credentials). The job config uses dummy credentials and `base_url` to point at it.

1. Build a distribution that contains the connector (Java 8/11/17):
   ```bash
   ./mvnw clean install -DskipTests -Dskip.spotless=true
   tar -xzf seatunnel-dist/target/apache-seatunnel-*-bin.tar.gz -C /some/dir
   ```
2. Run the demo from this folder:
   ```bash
   export SEATUNNEL_HOME=/some/dir/apache-seatunnel-<version>
   ./run.sh          # expect 3 rows read and written, 0 failed
   ./run.sh --bad    # expect: CleverTap cursor request failed with HTTP 401: Invalid credentials
   ./run.sh --stream # streaming/polling for ~35 s: u1-u3 once, then u4 once when the mock adds a new event
   ```

In batch mode the last lines show what the mock server received: one `POST` for the cursor, then `GET cursor=c1` twice (the in-progress retry) and `GET cursor=c2`.

To test with a real account, copy `clevertap_demo.conf`, remove `base_url`, and set your own `account_id`, `passcode`, `region`, `event_name` and a small date range.
