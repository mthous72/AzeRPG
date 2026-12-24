# Embedding recall on the replay (#1083)

Written by `client/tool/measure/embedding_recall.py`. Top 3 within 100 tokens. Asks whose detail no candidate holds are left out. "Today" is the whole prompt as the app builds it; "today or embedding" is what adding the matches would hold.

| Model | Turn | Wording | Asks | Keyword top 3 | Embedding top 3 | Median rank | Today | Today or embedding |
|---|---|---|---|---|---|---|---|---|
| sentence-transformers/all-minilm-l6-v2 | 100 | own | 14 | 12 | 12 | 1 | 11 | 14 |
| sentence-transformers/all-minilm-l6-v2 | 100 | other | 14 | 0 | 4 | 6.5 | 5 | 7 |
| sentence-transformers/all-minilm-l6-v2 | 200 | own | 16 | 14 | 14 | 1 | 13 | 16 |
| sentence-transformers/all-minilm-l6-v2 | 200 | other | 16 | 0 | 5 | 6.5 | 9 | 12 |
| sentence-transformers/all-minilm-l6-v2 | 300 | own | 16 | 14 | 14 | 1 | 13 | 16 |
| sentence-transformers/all-minilm-l6-v2 | 300 | other | 16 | 0 | 5 | 6.5 | 3 | 7 |
| baai/bge-base-en-v1.5 | 100 | own | 14 | 12 | 13 | 1 | 11 | 14 |
| baai/bge-base-en-v1.5 | 100 | other | 14 | 0 | 11 | 1.5 | 5 | 12 |
| baai/bge-base-en-v1.5 | 200 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| baai/bge-base-en-v1.5 | 200 | other | 16 | 0 | 13 | 1 | 9 | 14 |
| baai/bge-base-en-v1.5 | 300 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| baai/bge-base-en-v1.5 | 300 | other | 16 | 0 | 13 | 1 | 3 | 14 |
| intfloat/e5-base-v2 | 100 | own | 14 | 12 | 11 | 1 | 11 | 14 |
| intfloat/e5-base-v2 | 100 | other | 14 | 0 | 6 | 4.5 | 5 | 9 |
| intfloat/e5-base-v2 | 200 | own | 16 | 14 | 13 | 1 | 13 | 16 |
| intfloat/e5-base-v2 | 200 | other | 16 | 0 | 8 | 3.5 | 9 | 14 |
| intfloat/e5-base-v2 | 300 | own | 16 | 14 | 13 | 1 | 13 | 16 |
| intfloat/e5-base-v2 | 300 | other | 16 | 0 | 8 | 3.5 | 3 | 9 |
| thenlper/gte-base | 100 | own | 14 | 12 | 13 | 1 | 11 | 14 |
| thenlper/gte-base | 100 | other | 14 | 0 | 10 | 2 | 5 | 11 |
| thenlper/gte-base | 200 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| thenlper/gte-base | 200 | other | 16 | 0 | 12 | 2 | 9 | 14 |
| thenlper/gte-base | 300 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| thenlper/gte-base | 300 | other | 16 | 0 | 12 | 2 | 3 | 13 |
| baai/bge-m3 | 100 | own | 14 | 12 | 13 | 1 | 11 | 14 |
| baai/bge-m3 | 100 | other | 14 | 0 | 8 | 2 | 5 | 11 |
| baai/bge-m3 | 200 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| baai/bge-m3 | 200 | other | 16 | 0 | 9 | 3 | 9 | 14 |
| baai/bge-m3 | 300 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| baai/bge-m3 | 300 | other | 16 | 0 | 9 | 3 | 3 | 11 |
| openai/text-embedding-3-small | 100 | own | 14 | 12 | 13 | 1 | 11 | 14 |
| openai/text-embedding-3-small | 100 | other | 14 | 0 | 11 | 1.5 | 5 | 12 |
| openai/text-embedding-3-small | 200 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| openai/text-embedding-3-small | 200 | other | 16 | 0 | 10 | 2 | 9 | 14 |
| openai/text-embedding-3-small | 300 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| openai/text-embedding-3-small | 300 | other | 16 | 0 | 10 | 2 | 3 | 11 |
| google/gemini-embedding-001 | 100 | own | 14 | 12 | 13 | 1 | 11 | 14 |
| google/gemini-embedding-001 | 100 | other | 14 | 0 | 10 | 2 | 5 | 11 |
| google/gemini-embedding-001 | 200 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| google/gemini-embedding-001 | 200 | other | 16 | 0 | 12 | 2 | 9 | 14 |
| google/gemini-embedding-001 | 300 | own | 16 | 14 | 15 | 1 | 13 | 16 |
| google/gemini-embedding-001 | 300 | other | 16 | 0 | 12 | 2 | 3 | 13 |

## Other words at turn 300, rank of the detail

| Detail | sentence-transformers/all-minilm-l6-v2 | baai/bge-base-en-v1.5 | intfloat/e5-base-v2 | thenlper/gte-base | baai/bge-m3 | openai/text-embedding-3-small | google/gemini-embedding-001 |
|---|---|---|---|---|---|---|---|
| gate-password | 44 | 2 | 256 | 17 | 12 | 7 | 8 |
| maren-debt | 65 | 217 | 13 | 446 | 147 | 3 | 4 |
| maren-debt | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| clerk-name | 11 | 1 | 1 | 3 | 1 | 1 | 1 |
| ari-promise | 8 | 1 | 1 | 1 | 1 | 1 | 1 |
| edrin-secret | 5 | 292 | 4 | 304 | 281 | 247 | 16 |
| hidden-key | 1 | 4 | 8 | 2 | 2 | 2 | 4 |
| memory@1 | 5 | 2 | 3 | 3 | 5 | 4 | 3 |
| world-fact@1 | 5 | 1 | 17 | 1 | 3 | 4 | 1 |
| memory@50 | 88 | 1 | 1 | 1 | 3 | 1 | 1 |
| world-fact@50 | 158 | 1 | 20 | 1 | 3 | 4 | 2 |
| memory@100 | 1 | 2 | 1 | 3 | 3 | 2 | 2 |
| world-fact@100 | 175 | 1 | 5 | 2 | 96 | 1 | 1 |
| memory@200 | 2 | 2 | 1 | 1 | 2 | 1 | 2 |
| world-fact@200 | 138 | 1 | 15 | 3 | 123 | 3 | 1 |
| relationship@200 | 1 | 1 | 1 | 1 | 6 | 1 | 2 |

## Cost

809 texts, 92625 characters, a model: sentence-transformers/all-minilm-l6-v2 $0.00012, baai/bge-base-en-v1.5 $0.00012, intfloat/e5-base-v2 $0.00012, thenlper/gte-base $0.00012, baai/bge-m3 $0.00027, openai/text-embedding-3-small $0.00045, google/gemini-embedding-001 $0.00336.
