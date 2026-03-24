import networkx as nx
import time

transition_weights = {
    ("authority","urgency"):0.3,
    ("urgency","credential"):0.6,
    ("credential","payment"):1.0,
    ("authority","payment"):1.2
}

class EscalationGraph:

    def __init__(self):
        self.graph = nx.DiGraph()
        self.score = 0
        self.transitions = 0
        self.stage_time = {}

    def add_transition(self, stage1, stage2):

        if stage1 == stage2:
            return

        now = time.time()

        self.graph.add_edge(stage1, stage2)

        if (stage1, stage2) in transition_weights:

            weight = transition_weights[(stage1, stage2)]

            if stage1 in self.stage_time:
                delta = now - self.stage_time[stage1]

                if delta < 10:
                    weight *= 1.5

            self.score += weight
            self.transitions += 1

        self.stage_time[stage2] = now

    def get_score(self):

        if self.transitions == 0:
            return 0

        self.transitions = min(self.transitions, 10)

        normalized = self.score / max(self.transitions, 1)

        return min(normalized, 1.0)

    def export_transitions(self):
        return list(self.graph.edges)

    def export_nodes(self):
        return list(self.graph.nodes)